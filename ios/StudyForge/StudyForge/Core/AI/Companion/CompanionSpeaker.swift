import AVFoundation

@MainActor
final class CompanionSpeaker {

    private let synthesizer = AVSpeechSynthesizer()
    private var isSessionActive = false

    func speak(_ text: String) {
        synthesizer.stopSpeaking(at: .immediate)
        activateSession()
        let utterance = AVSpeechUtterance(string: text)
        let isArabic = text.unicodeScalars.contains { (0x0600...0x06FF).contains($0.value) }
        utterance.voice = AVSpeechSynthesisVoice(language: isArabic ? "ar-SA" : AVSpeechSynthesisVoice.currentLanguageCode())
        utterance.prefersAssistiveTechnologySettings = true
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        guard isSessionActive else { return }
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        isSessionActive = false
    }

    private func activateSession() {
        guard !isSessionActive else { return }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)
            isSessionActive = true
        } catch {
            isSessionActive = false
        }
    }
}
