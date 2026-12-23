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

    var body: some View {
        NavigationStack {
            Form {
                Section("Kết nối AI") {
                    TextField("Địa chỉ API HTTPS", text: $endpoint)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("Máy chủ cần nhận JSON gồm message và conversation, sau đó trả về JSON có trường reply. Không nhập API key bí mật vào ứng dụng.")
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
                Section("Thông tin") {
                    LabeledContent("Phiên bản", value: "1.1.0")
                    Text("Nova AI dùng dịch vụ nhận diện và đọc giọng nói của iOS. Tính năng AI trực tuyến cần máy chủ tương thích được cấu hình.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Cài đặt")
        }
    }
}
