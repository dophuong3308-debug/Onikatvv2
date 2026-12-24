import Foundation

enum AIServiceError: LocalizedError {
    case backendNotConfigured
    case invalidResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .backendNotConfigured: return "Chưa cấu hình máy chủ AI. Hãy nhập địa chỉ HTTPS trong Cài đặt."
        case .invalidResponse: return "Máy chủ AI trả về dữ liệu không hợp lệ."
        case .server(let message): return message
        }
    }
}

final class AIService {
    static let shared = AIService()
    private init() {}

    private struct RequestBody: Encodable {
        let message: String
        let conversation: [ChatMessage]
        let model: String
    }

    private struct ResponseBody: Decodable {
        let reply: String?
        let error: String?
    }

    func send(_ text: String, history: [ChatMessage]) async throws -> String {
        let defaults = UserDefaults.standard
        let raw = defaults.string(forKey: "nova.ai.endpoint")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard let endpoint = URL(string: raw), endpoint.scheme?.lowercased() == "https", endpoint.host != nil else {
            throw AIServiceError.backendNotConfigured
        }

        let model = defaults.string(forKey: "nova.ai.model") ?? AIModelTier.standard.rawValue
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60
        request.httpBody = try JSONEncoder().encode(RequestBody(message: text, conversation: history, model: model))

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AIServiceError.invalidResponse }
        guard let decoded = try? JSONDecoder().decode(ResponseBody.self, from: data) else {
            if !(200..<300).contains(http.statusCode) {
                throw AIServiceError.server("Máy chủ AI báo lỗi HTTP \(http.statusCode).")
            }
            throw AIServiceError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw AIServiceError.server(decoded.error ?? "Máy chủ AI báo lỗi HTTP \(http.statusCode).")
        }
        guard let reply = decoded.reply, !reply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIServiceError.invalidResponse
        }
        return reply
    }
}
