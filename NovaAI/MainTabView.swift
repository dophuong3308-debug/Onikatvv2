import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            ChatView()
                .tabItem { Label("Trò chuyện", systemImage: "bubble.left.and.bubble.right") }
            VoiceChatView()
                .tabItem { Label("Giọng nói", systemImage: "waveform") }
            LibraryView()
                .tabItem { Label("Thư viện", systemImage: "folder") }
            SettingsView()
                .tabItem { Label("Cài đặt", systemImage: "gearshape") }
        }
        .tint(.cyan)
    }
}

struct SettingsView: View {
    @AppStorage("nova.voice.rate") private var speechRate = 0.5
    @AppStorage("nova.language") private var language = "System"
    @AppStorage("nova.ai.endpoint") private var endpoint = ""
    @AppStorage("nova.ai.model") private var selectedModel = AIModelTier.standard.rawValue

    private var currentModel: AIModelTier {
        AIModelTier(rawValue: selectedModel) ?? .standard
    }

    private var appVersionLabel: String {
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String ?? "1.4.7"
        let build = info["CFBundleVersion"] as? String ?? "147"
        return "\(version) · Build \(build)"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Mô hình AI", selection: $selectedModel) {
                        ForEach(AIModelTier.allCases) { model in
                            Text(model.displayName).tag(model.rawValue)
                        }
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        Text(currentModel.displayName).font(.headline)
                        Text(currentModel.detail)
                            .font(.footnote).foregroundStyle(.secondary)
                        Label("Miễn phí trong ứng dụng · Không thuê bao", systemImage: "checkmark.seal.fill")
                            .font(.footnote).foregroundStyle(.green)
                    }.padding(.vertical, 4)
                } header: {
                    Text("Chọn mô hình")
                } footer: {
                    Text("Cả ba cấp đều mở khóa trong ứng dụng Nova AI. Chất lượng và tốc độ thực tế phụ thuộc mô hình mà máy chủ AI kết nối.")
                }

                Section("Kết nối AI") {
                    TextField("https://ten-may-chu.onrender.com/chat", text: $endpoint)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("Nhập địa chỉ HTTPS đầy đủ kết thúc bằng /chat, ví dụ https://ten-may-chu.onrender.com/chat. Máy chủ nhận JSON gồm message, conversation và model, rồi trả về JSON có trường reply. Không nhập API key bí mật vào ứng dụng.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Giọng đọc") {
                    Picker("Ngôn ngữ", selection: $language) {
                        Text("Theo thiết bị").tag("System")
                        Text("Tiếng Anh").tag("en-US")
                        Text("Tiếng Việt").tag("vi-VN")
                    }
                    VStack(alignment: .leading) {
                        Text("Tốc độ đọc")
                        Slider(value: $speechRate, in: 0.35...0.65)
                    }
                }
                Section("Chính sách sử dụng") {
                    Label("Không có gói trả phí hoặc khóa mô hình trong ứng dụng", systemImage: "infinity")
                    Text("Nova AI không giới hạn thời gian truy cập theo thiết kế. Dịch vụ trực tuyến vẫn phụ thuộc khả năng hoạt động, chính sách và tài nguyên của máy chủ được cấu hình.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Thông tin") {
                    LabeledContent("Phiên bản", value: appVersionLabel)
                    Text("Nova AI dùng dịch vụ nhận diện và đọc giọng nói của iOS. Tính năng AI trực tuyến cần máy chủ tương thích được cấu hình.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Cài đặt")
        }
    }
}
