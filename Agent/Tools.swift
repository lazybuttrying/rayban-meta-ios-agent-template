import Foundation

enum ToolSafety: String, Sendable {
    case readOnly
    case localWrite
    case externalWrite
    case disabled
}

struct ToolDefinition: Equatable, Sendable {
    let name: String
    let summary: String
    let safety: ToolSafety
}

enum ToolCatalog {
    static let definitions: [ToolDefinition] = [
        ToolDefinition(name: "save_note", summary: "Save a local note", safety: .localWrite),
        ToolDefinition(name: "create_reminder", summary: "Create a reminder", safety: .localWrite),
        ToolDefinition(name: "search_web", summary: "Search the web through your backend", safety: .readOnly),
        ToolDefinition(name: "send_message", summary: "Send a message", safety: .externalWrite),
        ToolDefinition(name: "control_home", summary: "Control a smart home device", safety: .externalWrite),
        ToolDefinition(name: "unlock_door", summary: "Unlock a door", safety: .disabled)
    ]

    static func definition(named name: String) -> ToolDefinition? {
        definitions.first { $0.name == name }
    }
}

enum ConfirmationPolicy {
    static func requiresConfirmation(
        for definition: ToolDefinition,
        confirmLocalWrites: Bool = true
    ) -> Bool {
        switch definition.safety {
        case .readOnly:
            return false
        case .localWrite:
            return confirmLocalWrites
        case .externalWrite, .disabled:
            return true
        }
    }

    static func canExecute(_ definition: ToolDefinition) -> Bool {
        definition.safety != .disabled
    }
}

struct SavedNote: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    let createdAt: Date
    let title: String
    let body: String
}

@MainActor
final class ToolExecutor: ObservableObject {
    @Published private(set) var notes: [SavedNote] = []
    @Published private(set) var lastResult: String?

    func execute(_ action: ProposedAction) async throws -> String {
        guard let definition = ToolCatalog.definition(named: action.tool) else {
            throw AppError.unknownTool(action.tool)
        }
        guard ConfirmationPolicy.canExecute(definition) else {
            throw AppError.actionRejected
        }

        let result: String
        switch action.tool {
        case "save_note":
            let note = SavedNote(
                id: UUID(),
                createdAt: Date(),
                title: action.arguments["title"] ?? "Glasses note",
                body: action.arguments["body"] ?? ""
            )
            notes.insert(note, at: 0)
            result = "Saved note: \(note.title)"
        case "create_reminder":
            result = "Reminder draft created. Connect EventKit to finish this tool."
        case "search_web":
            result = "Search is not connected yet. Route it through your backend."
        case "send_message", "control_home":
            result = "External tool is stubbed. Add a real integration with audit logging."
        default:
            throw AppError.unknownTool(action.tool)
        }

        lastResult = result
        return result
    }
}
