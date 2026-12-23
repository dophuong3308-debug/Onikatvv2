import Foundation

enum AIServiceError: LocalizedError {
    case backendNotConfigured
    case invalidResponse
    case server(String)
    var errorDescription: String? {
        switch self {
        case .backendNotConfigured: return "AI service is not connected. Configure NOVA_AI_ENDPOINT in the app build settings."
        case .invalidResponse: return "The AI server returned an unreadable response."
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
    }
    private struct ResponseBody: Decodable { let reply: String }

    func send(_ text: String, history: [ChatMessage]) async throws -> String {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "NOVA_AI_ENDPOINT") as? String,
              let endpoint = URL(string: raw), endpoint.scheme == "https" else {
            throw AIServiceError.backendNotConfigured
        }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60
        request.httpBody = try JSONEncoder().encode(RequestBody(message: text, conversation: history))
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AIServiceError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw AIServiceError.server("AI server error (HTTP \(http.statusCode)).")
        }
        guard let decoded = try? JSONDecoder().decode(ResponseBody.self, from: data),
              !decoded.reply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIServiceError.invalidResponse
        }
        return decoded.reply
    }
}
