import http from "node:http";

const PORT = Number(process.env.PORT || 8080);
const MAX_BODY_BYTES = 256 * 1024;
const MAX_HISTORY = 40;
const rateBuckets = new Map();
const RATE_LIMIT = Number(process.env.RATE_LIMIT_PER_MINUTE || 30);
const RATE_WINDOW_MS = 60_000;

const tiers = {
  "nova-standard": {
    provider: process.env.NOVA_STANDARD_PROVIDER || "openai",
    model: process.env.NOVA_STANDARD_MODEL || "gpt-4.1-mini",
    fallbackProvider: process.env.NOVA_STANDARD_FALLBACK_PROVIDER || "gemini",
    fallbackModel: process.env.NOVA_STANDARD_FALLBACK_MODEL || "gemini-2.5-flash"
  },
  "nova-astra": {
    provider: process.env.NOVA_ASTRA_PROVIDER || "gemini",
    model: process.env.NOVA_ASTRA_MODEL || "gemini-2.5-flash",
    fallbackProvider: process.env.NOVA_ASTRA_FALLBACK_PROVIDER || "openai",
    fallbackModel: process.env.NOVA_ASTRA_FALLBACK_MODEL || "gpt-4.1-mini"
  },
  "nova-astra-ultra": {
    provider: process.env.NOVA_ASTRA_ULTRA_PROVIDER || "openai",
    model: process.env.NOVA_ASTRA_ULTRA_MODEL || "gpt-4.1",
    fallbackProvider: process.env.NOVA_ASTRA_ULTRA_FALLBACK_PROVIDER || "gemini",
    fallbackModel: process.env.NOVA_ASTRA_ULTRA_FALLBACK_MODEL || "gemini-2.5-pro"
  }
};

const SYSTEM_PROMPT = [
  "You are Nova AI, a capable, careful and helpful assistant.",
  "Understand the user's language and normally answer in that language.",
  "Use conversation history to preserve context and avoid asking for information already provided.",
  "For complex requests, reason carefully and present clear, structured steps.",
  "Distinguish verified facts from uncertainty. Never invent sources, actions, or test results.",
  "If a request is ambiguous, ask one focused clarification question."
].join(" ");

function json(res, status, value) {
  res.writeHead(status, {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff"
  });
  res.end(JSON.stringify(value));
}

function readBody(req) {
  return new Promise((resolve, reject) => {
    let size = 0;
    const chunks = [];
    req.on("data", chunk => {
      size += chunk.length;
      if (size > MAX_BODY_BYTES) {
        reject(Object.assign(new Error("Request body too large."), { status: 413 }));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on("end", () => {
      try { resolve(JSON.parse(Buffer.concat(chunks).toString("utf8"))); }
      catch { reject(Object.assign(new Error("Invalid JSON body."), { status: 400 })); }
    });
    req.on("error", reject);
  });
}

function cleanHistory(value, currentMessage) {
  if (!Array.isArray(value)) return [];
  const items = value.slice(-MAX_HISTORY).flatMap(item => {
    if (!item || !["user", "assistant"].includes(item.role) || typeof item.text !== "string") return [];
    const text = item.text.trim().slice(0, 12_000);
    return text ? [{ role: item.role, text }] : [];
  });
  const last = items.at(-1);
  if (last?.role === "user" && last.text === currentMessage) items.pop();
  return items;
}

function checkRateLimit(key) {
  const now = Date.now();
  const bucket = rateBuckets.get(key) || { start: now, count: 0 };
  if (now - bucket.start >= RATE_WINDOW_MS) {
    bucket.start = now;
    bucket.count = 0;
  }
  bucket.count += 1;
  rateBuckets.set(key, bucket);
  if (rateBuckets.size > 5000) {
    for (const [ip, value] of rateBuckets) {
      if (now - value.start > RATE_WINDOW_MS) rateBuckets.delete(ip);
    }
  }
  return bucket.count <= RATE_LIMIT;
}

function conversationToOpenAI(history, message) {
  return [
    ...history.map(item => ({
      role: item.role,
      content: [{ type: "input_text", text: item.text }]
    })),
    { role: "user", content: [{ type: "input_text", text: message }] }
  ];
}

async function callOpenAI(model, history, message) {
  const key = process.env.OPENAI_API_KEY;
  if (!key) throw new Error("OpenAI provider is not configured on the server.");
  const response = await fetch(process.env.OPENAI_API_URL || "https://api.openai.com/v1/responses", {
    method: "POST",
    headers: { "Authorization": `Bearer ${key}`, "Content-Type": "application/json" },
    body: JSON.stringify({
      model,
      instructions: SYSTEM_PROMPT,
      input: conversationToOpenAI(history, message),
      max_output_tokens: 1800
    }),
    signal: AbortSignal.timeout(55_000)
  });
  const data = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(data.error?.message || `OpenAI returned HTTP ${response.status}.`);
  const outputText = data.output_text || (data.output || [])
    .flatMap(item => item.content || [])
    .filter(item => item.type === "output_text")
    .map(item => item.text)
    .join("\n");
  if (!outputText?.trim()) throw new Error("OpenAI returned an empty response.");
  return outputText.trim();
}

async function callGemini(model, history, message) {
  const key = process.env.GEMINI_API_KEY;
  if (!key) throw new Error("Gemini provider is not configured on the server.");
  const contents = [
    ...history.map(item => ({
      role: item.role === "assistant" ? "model" : "user",
      parts: [{ text: item.text }]
    })),
    { role: "user", parts: [{ text: message }] }
  ];
  const base = process.env.GEMINI_API_BASE || "https://generativelanguage.googleapis.com/v1beta";
  const response = await fetch(`${base}/models/${encodeURIComponent(model)}:generateContent`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      "x-goog-api-key": key
    },
    body: JSON.stringify({
      systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
      contents,
      generationConfig: { temperature: 0.7, maxOutputTokens: 1800 }
    }),
    signal: AbortSignal.timeout(55_000)
  });
  const data = await response.json().catch(() => ({}));
  if (!response.ok) throw new Error(data.error?.message || `Gemini returned HTTP ${response.status}.`);
  const answer = (data.candidates?.[0]?.content?.parts || [])
    .map(part => part.text || "").join("").trim();
  if (!answer) throw new Error("Gemini returned an empty response.");
  return answer;
}

async function callProvider(provider, model, history, message) {
  if (provider === "openai") return callOpenAI(model, history, message);
  if (provider === "gemini") return callGemini(model, history, message);
  throw new Error(`Unsupported AI provider: ${provider}`);
}

async function handleChat(req, res) {
  const clientToken = process.env.NOVA_CLIENT_TOKEN;
  if (clientToken) {
    const supplied = req.headers.authorization || "";
    if (supplied !== `Bearer ${clientToken}`) return json(res, 401, { error: "Unauthorized." });
  }

  const ip = (req.headers["x-forwarded-for"] || req.socket.remoteAddress || "unknown").toString().split(",")[0].trim();
  if (!checkRateLimit(ip)) return json(res, 429, { error: "Too many requests. Please try again shortly." });

  let body;
  try { body = await readBody(req); }
  catch (error) { return json(res, error.status || 400, { error: error.message }); }

  const message = typeof body.message === "string" ? body.message.trim() : "";
  if (!message || message.length > 12_000) return json(res, 400, { error: "message is required and must be at most 12000 characters." });

  const hasOpenAI = Boolean(process.env.OPENAI_API_KEY);
  const hasGemini = Boolean(process.env.GEMINI_API_KEY);
  if (!hasOpenAI && !hasGemini) {
    return json(res, 503, {
      error: "Nova AI chưa được cấu hình nhà cung cấp AI. Cần thêm OPENAI_API_KEY hoặc GEMINI_API_KEY trong Render Environment."
    });
  }

  const tier = tiers[body.model] ? body.model : "nova-standard";
  const config = tiers[tier];
  const history = cleanHistory(body.conversation, message);
  const attempts = [
    { provider: config.provider, model: config.model },
    { provider: config.fallbackProvider, model: config.fallbackModel }
  ];
  const failures = [];

  for (const attempt of attempts) {
    try {
      const reply = await callProvider(attempt.provider, attempt.model, history, message);
      return json(res, 200, { reply, provider: attempt.provider, model: attempt.model });
    } catch (error) {
      failures.push(`${attempt.provider}: ${error.message}`);
    }
  }
  console.error("All AI providers failed:", failures.join(" | "));
  const safeReasons = failures.map(item => {
    const [provider, ...parts] = item.split(": ");
    const reason = parts.join(": ");
    let hint = "nhà cung cấp AI đang gặp lỗi";
    if (/HTTP 401|unauthorized|invalid.*api.?key/i.test(reason)) hint = "khóa API không hợp lệ (401)";
    else if (/HTTP 403|forbidden|permission/i.test(reason)) hint = "khóa API không có quyền truy cập (403)";
    else if (/HTTP 404|not found/i.test(reason)) hint = "không tìm thấy model hoặc endpoint (404)";
    else if (/HTTP 429|rate.?limit|quota|resource.?exhausted/i.test(reason)) hint = "đã chạm giới hạn hoặc hạn mức (429)";
    else if (/not configured/i.test(reason)) hint = "chưa được cấu hình khóa API";
    else if (/timeout|abort/i.test(reason)) hint = "hết thời gian chờ kết nối";
    return `${provider}: ${hint}`;
  });
  return json(res, 502, {
    error: `Nova AI chưa kết nối được nhà cung cấp AI. ${safeReasons.join("; ")}. Kiểm tra khóa API, quyền truy cập và tên model trong Render Environment.`
  });
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url || "/", "http://localhost");
  if (req.method === "GET" && url.pathname === "/health") {
    return json(res, 200, {
      status: "ok",
      service: "nova-ai-backend",
      providersConfigured: {
        openai: Boolean(process.env.OPENAI_API_KEY),
        gemini: Boolean(process.env.GEMINI_API_KEY)
      }
    });
  }
  if (req.method === "POST" && url.pathname === "/chat") return handleChat(req, res);
  return json(res, 404, { error: "Not found." });
});

server.listen(PORT, "0.0.0.0", () => {
  console.log(`Nova AI backend listening on port ${PORT}`);
});
