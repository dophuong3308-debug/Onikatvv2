import Combine
import AVFoundation
import Speech
import Foundation

@MainActor
final class SpeechService: ObservableObject {
    @Published var transcript = ""
    @Published var isListening = false
    @Published var authorizationMessage: String?
    var onFinalTranscript: ((String) -> Void)?

    private let engine = AVAudioEngine()
    private let synthesizer = AVSpeechSynthesizer()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    func requestPermissions() async -> Bool {
        let speechOK = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
        let micOK = await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
        if !speechOK || !micOK {
            authorizationMessage = "Hãy cấp quyền Nhận dạng giọng nói và Micro trong Cài đặt iPhone."
        }
        return speechOK && micOK
    }

    func start(localeIdentifier: String = "vi-VN") async {
        guard await requestPermissions() else { return }
        stopListening()
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeIdentifier)),
              recognizer.isAvailable else {
            authorizationMessage = "Nhận dạng giọng nói hiện chưa khả dụng."
            return
        }
        transcript = ""
        let audioRequest = SFSpeechAudioBufferRecognitionRequest()
        audioRequest.shouldReportPartialResults = true
        request = audioRequest
        let input = engine.inputNode
        input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0)) { buffer, _ in
            audioRequest.append(buffer)
        }
        engine.prepare()
        do {
            try engine.start()
            isListening = true
            task = recognizer.recognitionTask(with: audioRequest) { [weak self] result, error in
                Task { @MainActor in
                    guard let self else { return }
                    if let result {
                        self.transcript = result.bestTranscription.formattedString
                        if result.isFinal {
                            let finalText = result.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
                            self.onFinalTranscript?(finalText)
                        }
                    }
                    if error != nil { self.stopListening() }
                }
            }
        } catch {
            authorizationMessage = error.localizedDescription
            stopListening()
        }
    }

    func stopListening() {
        if engine.isRunning { engine.stop() }
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        isListening = false
    }

    func speak(_ text: String, voiceIdentifier: String? = nil, rate: Float = AVSpeechUtteranceDefaultSpeechRate) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = rate
        if let voiceIdentifier, let voice = AVSpeechSynthesisVoice(identifier: voiceIdentifier) {
            utterance.voice = voice
        }
        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}