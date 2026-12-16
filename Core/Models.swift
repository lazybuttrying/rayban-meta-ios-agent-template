import Foundation

enum AssistantMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case ask
    case act
    case describe
    case readText

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ask: return "Ask"
        case .act: return "Act"
        case .describe: return "Describe"
        case .readText: return "Read Text"
        }
    }

    var systemImage: String {
        switch self {
        case .ask: return "questionmark.bubble"
        case .act: return "bolt"
        case .describe: return "eye"
        case .readText: return "text.viewfinder"
        }
    }

    var defaultQuestion: String {
        switch self {
        case .ask: return "What am I looking at?"
        case .act: return "Save a note about what I am looking at."
        case .describe: return "Describe the scene briefly."
        case .readText: return "Read the visible text."
        }
    }
}

enum RunState: Equatable, Sendable {
    case idle
    case listening
    case capturing
    case thinking
    case speaking
    case failed(String)

    var label: String {
        switch self {
        case .idle: return "Ready"
        case .listening: return "Listening"
        case .capturing: return "Capturing"
        case .thinking: return "Thinking"
        case .speaking: return "Speaking"
        case .failed(let message): return message
        }
    }

    var isRunning: Bool {
        switch self {
        case .idle, .failed: return false
        case .listening, .capturing, .thinking, .speaking: return true
        }
    }
}

struct CapturedPhoto: Sendable {
    let data: Data
    let capturedAt: Date
}

struct ProposedAction: Codable, Equatable, Sendable {
    let tool: String
    let arguments: [String: String]
    let summary: String
}

struct AssistantResponse: Codable, Equatable, Sendable {
    let spoken: String
    let detail: String
    let confidence: Double
    let needsClarification: Bool
    let proposedAction: ProposedAction?
}

struct HistoryRecord: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let createdAt: Date
    let mode: AssistantMode
    let question: String
    let spoken: String
    let detail: String
    let photoFileName: String?
}

enum AppError: LocalizedError, Sendable {
    case glassesNotConnected
    case captureTimedOut
    case speechUnavailable
    case providerUnavailable(String)
    case unknownTool(String)
    case actionRejected

    var errorDescription: String? {
        switch self {
        case .glassesNotConnected:
            return "Glasses are not connected."
        case .captureTimedOut:
            return "Photo capture timed out."
        case .speechUnavailable:
            return "Speech input is unavailable."
        case .providerUnavailable(let message):
            return message
        case .unknownTool(let name):
            return "Unknown tool: \(name)"
        case .actionRejected:
            return "Action was not approved."
        }
    }
}
