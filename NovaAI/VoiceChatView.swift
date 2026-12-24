import SwiftUI
import AVFoundation

struct VoiceChatView: View {
    @StateObject private var speech = SpeechService()
    @State private var language = "vi-VN"
    @State private var isVoiceModeActive = false
    @State private var isSending = false
    @State private var answer = ""
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                VStack(spacing: 0) {
                    Spacer(minLength: 12)
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [Color.cyan.opacity(0.95), Color.blue.opacity(0.72), Color.blue.opacity(0.18)],
                                    center: .init(x: 0.35, y: 0.3),
                                    startRadius: 8,
                                    endRadius: 190
                                )
                            )
                            .frame(width: min(geometry.size.width * 0.78, 330),
                                   height: min(geometry.size.width * 0.78, 330))
                            .shadow(color: .blue.opacity(0.22), radius: 30, y: 12)
                            .scaleEffect(speech.isListening ? 1.04 : 1.0)
                            .animation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true),
                                       value: speech.isListening)
                        Image(systemName: speech.isListening ? "waveform" : "sparkles")
                            .font(.system(size: 62, weight: .medium))
                            .foregroundStyle(.white.opacity(0.95))
                    }
                    .accessibilityLabel("Nova AI voice assistant")

                    Text("Nova AI")
                        .font(.system(size: 30, weight: .bold))
                        .padding(.top, 22)
                    Text(statusText)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.top, 8)

                    ScrollView {
                        VStack(spacing: 12) {
                            if !speech.transcript.isEmpty {
                                Text(speech.transcript)
                                    .font(.system(size: 18))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(15)
                                    .background(Color(uiColor: .secondarySystemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 18))
                            }
                            if !answer.isEmpty {
                                Text(answer)
                                    .font(.system(size: 18))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(15)
                                    .background(Color.cyan.opacity(0.13))
                                    .clipShape(RoundedRectangle(cornerRadius: 18))
                            }
                            if let errorText {
                                Text(errorText)
                                    .font(.system(size: 15))
                                    .foregroundStyle(.orange)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .frame(maxHeight: geometry.size.height * 0.24)
                    .padding(.top, 18)

                    Spacer(minLength: 12)

                    Button(action: toggleVoiceMode) {
                        HStack(spacing: 12) {
                            Image(systemName: isVoiceModeActive ? "stop.fill" : "mic.fill")
                                .font(.system(size: 20, weight: .bold))
                            Text(isVoiceModeActive ? "Tắt trò chuyện trực tiếp" : "Bắt đầu trò chuyện")
                                .font(.system(size: 18, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 64)
                        .background(isVoiceModeActive ? Color.black : Color.cyan)
                        .foregroundStyle(isVoiceModeActive ? .white : .black)
                        .clipShape(Capsule())
                    }
                    .padding(.horizontal, 18)
                    .disabled(isSending)

                    HStack {
                        Picker("Ngôn ngữ", selection: $language) {
                            Text("Tiếng Việt").tag("vi-VN")
                            Text("English").tag("en-US")
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
                    .padding(.bottom, 18)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .navigationTitle("Nova AI")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                speech.onFinalTranscript = { finalText in
                    guard isVoiceModeActive, !finalText.isEmpty, !isSending else { return }
                    sendToAI(finalText)
                }
            }
            .onDisappear {
                isVoiceModeActive = false
                speech.stopListening()
                speech.stopSpeaking()
            }
            .alert("Quyền truy cập giọng nói", isPresented: Binding(
                get: { speech.authorizationMessage != nil },
                set: { if !$0 { speech.authorizationMessage = nil } }
            )) {
                Button("OK") { speech.authorizationMessage = nil }
            } message: {
                Text(speech.authorizationMessage ?? "")
            }
        }
    }

    private var statusText: String {
        if isSending { return "Nova AI đang suy nghĩ…" }
        if speech.isListening { return "Đang nghe — bạn có thể nói bất cứ lúc nào" }
        return isVoiceModeActive ? "Đang chuẩn bị nghe…" : "Chạm nút để bắt đầu hoặc kết thúc"
    }

    private func toggleVoiceMode() {
        if isVoiceModeActive {
            isVoiceModeActive = false
            speech.stopListening()
            speech.stopSpeaking()
            return
        }
        answer = ""
        errorText = nil
        isVoiceModeActive = true
        Task { await speech.start(localeIdentifier: language) }
    }

    private func sendToAI(_ prompt: String) {
        isSending = true
        speech.stopListening()
        errorText = nil
        Task {
            do {
                let reply = try await AIService.shared.send(prompt, history: [
                    ChatMessage(role: .user, text: prompt)
                ])
                answer = reply
                speech.speak(reply)
                if isVoiceModeActive {
                    try? await Task.sleep(nanoseconds: 900_000_000)
                    await speech.start(localeIdentifier: language)
                }
            } catch {
                errorText = error.localizedDescription
                if isVoiceModeActive {
                    try? await Task.sleep(nanoseconds: 500_000_000)
                    await speech.start(localeIdentifier: language)
                }
            }
            isSending = false
        }
    }
}