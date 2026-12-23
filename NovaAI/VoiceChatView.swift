import SwiftUI
import AVFoundation

struct VoiceChatView: View {
    @StateObject private var speech = SpeechService()
    @State private var language = "vi-VN"
    @State private var selectedVoice = ""
    @State private var speechRate: Float = AVSpeechUtteranceDefaultSpeechRate

    private var voices: [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix(String(language.prefix(2))) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: speech.isListening ? "waveform.circle.fill" : "waveform.circle")
                    .font(.system(size: 92)).foregroundStyle(.cyan)
                Text(speech.isListening ? "Listening…" : "Voice chat").font(.title2.bold())
                Text(speech.transcript.isEmpty ? "Tap the microphone and start speaking." : speech.transcript)
                    .multilineTextAlignment(.center).foregroundStyle(.secondary).padding(.horizontal)
                Button {
                    if speech.isListening { speech.stopListening() }
                    else { Task { await speech.start(localeIdentifier: language) } }
                } label: {
                    Label(speech.isListening ? "Stop listening" : "Start listening",
                          systemImage: speech.isListening ? "stop.fill" : "mic.fill")
                        .font(.headline).padding().frame(maxWidth: .infinity)
                        .background(Color.cyan).foregroundStyle(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }.padding(.horizontal)
                if !speech.transcript.isEmpty {
                    Button("Speak transcript") {
                        speech.speak(speech.transcript, voiceIdentifier: selectedVoice.isEmpty ? nil : selectedVoice, rate: speechRate)
                    }
                }
                Form {
                    Picker("Language", selection: $language) {
                        Text("Vietnamese").tag("vi-VN")
                        Text("English (US)").tag("en-US")
                    }
                    Picker("Voice", selection: $selectedVoice) {
                        Text("System default").tag("")
                        ForEach(voices, id: \.identifier) { voice in
                            Text("\(voice.name) · \(voice.quality == .enhanced ? "Enhanced" : "Standard")")
                                .tag(voice.identifier)
                        }
                    }
                    Slider(value: $speechRate, in: 0.35...0.6) { Text("Speech speed") }
                }.frame(height: 190)
                Spacer()
            }
            .navigationTitle("Voice")
            .alert("Voice access", isPresented: Binding(
                get: { speech.authorizationMessage != nil },
                set: { if !$0 { speech.authorizationMessage = nil } }
            )) {
                Button("OK") { speech.authorizationMessage = nil }
            } message: { Text(speech.authorizationMessage ?? "") }
        }
    }
}
