import Foundation

struct InboxItem: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let createdAt: Date
    let source: String
    let sender: String
    let text: String
}

enum TriageDecision: String, Sendable {
    case speakNow
    case batch
    case storeSilently

    var label: String {
        switch self {
        case .speakNow: return "Speak now"
        case .batch: return "Batch"
        case .storeSilently: return "Store silently"
        }
    }
}

struct TriageResult: Equatable, Sendable {
    let decision: TriageDecision
    let score: Int
    let reasons: [String]
}

struct NotificationTriageEngine: Sendable {
    var urgentKeywords: [String] = [
        "urgent", "emergency", "verification code", "security alert",
        "delivery failed", "flight cancelled", "payment failed"
    ]
    var allowedSenders: Set<String> = []
    var quietStartHour: Int = 23
    var quietEndHour: Int = 7

    func evaluate(_ item: InboxItem, now: Date = Date(), calendar: Calendar = .current) -> TriageResult {
        var score = 0
        var reasons: [String] = []
        let lowercased = item.text.lowercased()

        for keyword in urgentKeywords where lowercased.contains(keyword.lowercased()) {
            score += 50
            reasons.append("Urgent keyword: \(keyword)")
        }

        if allowedSenders.contains(item.sender) {
            score += 30
            reasons.append("Allowed sender")
        }

        if lowercased.contains("?") {
            score += 10
            reasons.append("Contains a question")
        }

        let hour = calendar.component(.hour, from: now)
        let isQuiet = isQuietHour(hour)
        if isQuiet {
            score -= 40
            reasons.append("Quiet hours")
        }

        let decision: TriageDecision
        if score >= 50 {
            decision = .speakNow
        } else if score >= 20 {
            decision = .batch
        } else {
            decision = .storeSilently
        }

        return TriageResult(decision: decision, score: score, reasons: reasons)
    }

    func isQuietHour(_ hour: Int) -> Bool {
        if quietStartHour == quietEndHour {
            return false
        }
        if quietStartHour < quietEndHour {
            return hour >= quietStartHour && hour < quietEndHour
        }
        return hour >= quietStartHour || hour < quietEndHour
    }
}

@MainActor
final class InboxStore: ObservableObject {
    static let shared = InboxStore()

    @Published private(set) var items: [InboxItem] = []
    @Published private(set) var results: [UUID: TriageResult] = [:]

    private let engine = NotificationTriageEngine()

    func add(source: String, sender: String, text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let item = InboxItem(
            id: UUID(),
            createdAt: Date(),
            source: source,
            sender: sender.isEmpty ? "Unknown" : sender,
            text: trimmed
        )
        items.insert(item, at: 0)
        results[item.id] = engine.evaluate(item)
    }

    func remove(_ item: InboxItem) {
        items.removeAll { $0.id == item.id }
        results[item.id] = nil
    }

    func spokenDigest(limit: Int = 3) -> String {
        let selected = items.prefix(limit)
        guard !selected.isEmpty else {
            return "No new items."
        }
        let lines = selected.map { "\($0.sender): \($0.text)" }
        return TextTrimming.spokenAnswer(lines.joined(separator: ". "), maxSentences: 3, maxCharacters: 320)
    }
}
