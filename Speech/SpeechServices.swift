import AVFoundation
import Foundation

protocol SpeechInputService: Sendable {
    func listen(timeoutSeconds: Double) async throws -> String
}

struct MockSpeechInputService: SpeechInputService {
    var transcript: String = "What am I looking at?"

    func listen(timeoutSeconds: Double) async throws -> String {
        try await Task.sleep(nanoseconds: 200_000_000)
        return transcript
    }
}

@MainActor
protocol SpeechOutputService: AnyObject {
    func speak(_ text: String, rate: Float)
    func stop()
}

@MainActor
final class SystemSpeechOutputService: SpeechOutputService {
    private let synthesizer = AVSpeechSynthesizer()

    func speak(_ text: String, rate: Float) {
        stop()
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = rate
        utterance.voice = AVSpeechSynthesisVoice(language: Locale.current.identifier)
        synthesizer.speak(utterance)
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }
}

@MainActor
final class MockSpeechOutputService: SpeechOutputService {
    private(set) var spokenTexts: [String] = []

    func speak(_ text: String, rate: Float) {
        spokenTexts.append(text)
    }

    func stop() {}
}
