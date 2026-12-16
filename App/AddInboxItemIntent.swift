import AppIntents
import Foundation

struct AddInboxItemIntent: AppIntent {
    static var title: LocalizedStringResource = "Add to Glasses Inbox"
    static var description = IntentDescription(
        "Adds text to the glasses notification inbox for triage and spoken digest."
    )

    @Parameter(title: "Source")
    var source: String

    @Parameter(title: "Sender")
    var sender: String

    @Parameter(title: "Text")
    var text: String

    @MainActor
    func perform() async throws -> some IntentResult {
        InboxStore.shared.add(source: source, sender: sender, text: text)
        return .result()
    }
}
