import SwiftUI
import AVFoundation

struct VoiceChatView: View {
    @StateObject private var speech = SpeechService()
    @State private var language = "vi-VN"
    @State private var selectedVoice = ""
    @State private var speechRate = Double(AVSpeechUtteranceDefaultSpeechRate)
    @State private var isSending = false
    @State private var answer = ""
    @State private var errorText: String?

    private var voices: [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix(String(language.prefix(2))) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Spacer()
                Image(systemName: speech.isListening ? "waveform.circle.fill" : "waveform.circle")
                    .font(.system(size: 82)).foregroundStyle(.cyan)
                Text(speech.isListening ? "Đang nghe…" : "Trò chuyện bằng giọng nói")
                    .font(.title2.bold())
                Text(speech.transcript.isEmpty ? "Nhấn micro và nói câu hỏi của bạn." : speech.transcript)
                    .multilineTextAlignment(.center).foregroundStyle(.secondary).padding(.horizontal)
                Button {
                    if speech.isListening {
                        speech.stopListening()
                    } else {
                        Task { await speech.start(localeIdentifier: language) }
                    }
                } label: {
                    Label(speech.isListening ? "Dừng nghe" : "Bắt đầu nói",
                          systemImage: speech.isListening ? "stop.fill" : "mic.fill")
                        .font(.headline).padding().frame(maxWidth: .infinity)
                        .background(Color.cyan).foregroundStyle(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }.padding(.horizontal)

                Button(action: sendToAI) {
                    if isSending {
                        ProgressView().tint(.primary)
                    } else {
                        Label("Gửi đến Nova AI", systemImage: "paperplane.fill")
                    }
                }
                .disabled(isSending || speech.transcript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .buttonStyle(.borderedProminent)

                if !answer.isEmpty {
                    ScrollView {
                        Text(answer).frame(maxWidth: .infinity, alignment: .leading)
                            .padding().background(Color.gray.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }.frame(maxHeight: 140).padding(.horizontal)
                    Button {
                        speech.speak(answer, voiceIdentifier: selectedVoice.isEmpty ? nil : selectedVoice, rate: Float(speechRate))
                    } label: {
                        Label("Đọc câu trả lời", systemImage: "speaker.wave.2.fill")
                    }
                }

                if let errorText {
                    Text(errorText).font(.footnote).foregroundStyle(.orange).padding(.horizontal)
                }

                Form {
                    Picker("Ngôn ngữ", selection: $language) {
                        Text("Tiếng Việt").tag("vi-VN")
                        Text("English (US)").tag("en-US")
                    }
                    Picker("Giọng đọc", selection: $selectedVoice) {
                        Text("Mặc định").tag("")
                        ForEach(voices, id: \.identifier) { voice in
                            Text("\(voice.name) · \(voice.quality == .enhanced ? "Enhanced" : "Standard")")
                                .tag(voice.identifier)
                        }
                    }
                    VStack(alignment: .leading) {
                        Text("Tốc độ đọc")
                        Slider(value: $speechRate, in: 0.35...0.6)
                    }
                }.frame(height: 190)
                Spacer(minLength: 4)
            }
            .navigationTitle("Giọng nói")
            .alert("Quyền truy cập giọng nói", isPresented: Binding(
                get: { speech.authorizationMessage != nil },
                set: { if !$0 { speech.authorizationMessage = nil } }
            )) {
                Button("OK") { speech.authorizationMessage = nil }
            } message: { Text(speech.authorizationMessage ?? "") }
        }
    }

    private func sendToAI() {
        let prompt = speech.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, !isSending else { return }
        isSending = true
        errorText = nil
        Task {
            do {
                answer = try await AIService.shared.send(prompt, history: [
                    ChatMessage(role: .user, text: prompt)
                ])
            } catch {
                errorText = error.localizedDescription
            }
            isSending = false
        }
    }
}
