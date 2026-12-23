import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            ChatView().tabItem { Label("Chat", systemImage: "bubble.left.and.bubble.right") }
            VoiceChatView().tabItem { Label("Voice", systemImage: "waveform") }
            LibraryView().tabItem { Label("Library", systemImage: "folder") }
            SettingsView().tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(.cyan)
    }
}

struct SettingsView: View {
    @AppStorage("nova.voice.rate") private var speechRate = 0.5
    @AppStorage("nova.language") private var language = "System"
    var body: some View {
        NavigationStack {
            Form {
                Section("Voice") {
                    Picker("Language", selection: $language) {
                        Text("System").tag("System")
                        Text("English").tag("en-US")
                        Text("Vietnamese").tag("vi-VN")
                    }
                    VStack(alignment: .leading) {
                        Text("Speech speed")
                        Slider(value: $speechRate, in: 0.35...0.65)
                    }
                }
                Section("About") {
                    LabeledContent("Version", value: "1.0.0")
                    Text("Offline interface and device speech features work without an account. Online AI chat requires a configured private backend.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
        }
    }
}
