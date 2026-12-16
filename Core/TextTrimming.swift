import Foundation

enum TextTrimming {
    static func spokenAnswer(_ text: String, maxSentences: Int = 2, maxCharacters: Int = 220) -> String {
        let normalized = text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        var sentences: [String] = []
        var current = ""

        for character in normalized {
            current.append(character)
            if ".!?".contains(character) {
                let sentence = current.trimmingCharacters(in: .whitespaces)
                if !sentence.isEmpty {
                    sentences.append(sentence)
                }
                current = ""
                if sentences.count == maxSentences {
                    break
                }
            }
        }

        if sentences.count < maxSentences {
            let tail = current.trimmingCharacters(in: .whitespaces)
            if !tail.isEmpty {
                sentences.append(tail)
            }
        }

        let joined = sentences.joined(separator: " ")
        guard joined.count > maxCharacters else { return joined }
        let end = joined.index(joined.startIndex, offsetBy: maxCharacters)
        return String(joined[..<end]).trimmingCharacters(in: .whitespaces) + "..."
    }
}
