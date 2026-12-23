import Foundation

enum AIModelTier: String, CaseIterable, Identifiable {
    case standard = "nova-standard"
    case astra = "nova-astra"
    case astraUltra = "nova-astra-ultra"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .standard: return "Nova AI Standard"
        case .astra: return "Nova AI Astra"
        case .astraUltra: return "Nova AI Astra Ultra"
        }
    }

    var detail: String {
        switch self {
        case .standard:
            return "Trò chuyện hằng ngày và câu hỏi thông thường."
        case .astra:
            return "Dành cho phân tích sâu, lập luận nhiều bước và công việc phức tạp."
        case .astraUltra:
            return "Cấp cao nhất trong giao diện Nova AI, dành cho tác vụ suy luận chuyên sâu."
        }
    }
}
