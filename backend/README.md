# Nova AI Backend

A small Node.js HTTPS-ready backend for the Nova AI iOS client. It accepts `POST /chat` with `{ message, conversation, model }` and returns `{ reply }`. It supports OpenAI Responses API and Google Gemini GenerateContent, with configurable provider routing and fallback.

## Deploy

Deploy this folder using the included Dockerfile (Render blueprint is at `backend/render.yaml`). The hosting platform must provide HTTPS. Add `OPENAI_API_KEY` and `GEMINI_API_KEY` as server-side environment secrets. Never commit real keys or put provider keys in the IPA.

Set the iOS app's API endpoint to `https://YOUR-SERVICE-DOMAIN/chat`. `GET /health` reports service health and whether provider keys are configured; it never reveals the keys.

## Request

`POST /chat`, `Content-Type: application/json`

~~~json
{
  "message": "Xin chào Nova AI",
  "conversation": [],
  "model": "nova-standard"
}
~~~

The supported model tier IDs are `nova-standard`, `nova-astra`, and `nova-astra-ultra`. Provider/model routing is controlled by environment variables; display labels in the app do not themselves change model intelligence.

## Response

Success: `{"reply":"...","provider":"openai","model":"gpt-4.1-mini"}`. Errors use a non-2xx status and an `error` field.

## Security and cost

- Provider API keys are read only from server environment variables.
- Optional `NOVA_CLIENT_TOKEN` can protect `/chat`; if enabled, update the iOS client to send the same app token. Do not use a provider API key as this token.
- Per-IP request throttling and request-size limits are enabled.
- Provider usage may incur charges and rate limits. This backend does not make paid provider usage free or unlimited.
- Put the service behind a hosting provider's HTTPS endpoint; do not expose the Node process directly on public HTTP.
