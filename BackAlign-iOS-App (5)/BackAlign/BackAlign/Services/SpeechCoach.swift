import AVFoundation
import UIKit

@MainActor
final class SpeechCoach: ObservableObject {
    @Published var isVoiceEnabled: Bool = true
    private let synthesizer = AVSpeechSynthesizer()
    private var lastSpokenText: String = ""
    private var lastSpokenTime: Date = .distantPast
    private let hapticGenerator = UINotificationFeedbackGenerator()

    func speakCueIfNeeded(_ text: String, status: PostureStatus) {
        guard isVoiceEnabled else { return }
        let now = Date()
        let minimumGap: TimeInterval = (text == lastSpokenText) ? 8.0 : 3.5
        guard now.timeIntervalSince(lastSpokenTime) >= minimumGap else { return }

        lastSpokenText = text
        lastSpokenTime = now

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.49
        synthesizer.speak(utterance)

        switch status {
        case .aligned:
            hapticGenerator.notificationOccurred(.success)
        case .caution:
            hapticGenerator.notificationOccurred(.warning)
        default:
            break
        }
    }

    func announceRepCompleted(_ repNumber: Int, target: Int) {
        hapticGenerator.notificationOccurred(.success)
        guard isVoiceEnabled else { return }
        let text = repNumber >= target
            ? "Target reached! Great control."
            : "Rep \(repNumber) complete."
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.50
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
