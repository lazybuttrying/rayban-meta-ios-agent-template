import XCTest
@testable import RayBanMetaAgent

final class TemplateTests: XCTestCase {
    func testSpokenAnswerKeepsTwoSentences() {
        let result = TextTrimming.spokenAnswer("First sentence. Second sentence. Third sentence.")
        XCTAssertEqual(result, "First sentence. Second sentence.")
    }

    func testExternalWriteRequiresConfirmation() {
        let definition = ToolCatalog.definition(named: "send_message")
        XCTAssertNotNil(definition)
        XCTAssertTrue(ConfirmationPolicy.requiresConfirmation(for: definition!))
    }

    func testDisabledToolCannotExecute() {
        let definition = ToolCatalog.definition(named: "unlock_door")
        XCTAssertNotNil(definition)
        XCTAssertFalse(ConfirmationPolicy.canExecute(definition!))
    }

    func testUrgentNotificationSpeaksNow() {
        let engine = NotificationTriageEngine(quietStartHour: 0, quietEndHour: 0)
        let item = InboxItem(
            id: UUID(),
            createdAt: Date(),
            source: "Manual",
            sender: "Bank",
            text: "Urgent security alert for your account."
        )
        let result = engine.evaluate(item)
        XCTAssertEqual(result.decision, .speakNow)
        XCTAssertGreaterThanOrEqual(result.score, 50)
    }

    func testQuietHoursWrapMidnight() {
        let engine = NotificationTriageEngine(quietStartHour: 23, quietEndHour: 7)
        XCTAssertTrue(engine.isQuietHour(23))
        XCTAssertTrue(engine.isQuietHour(3))
        XCTAssertFalse(engine.isQuietHour(12))
    }

    func testAssistantResponseDecoding() throws {
        let json = """
        {
          "spoken": "Short answer.",
          "detail": "Longer detail.",
          "confidence": 0.9,
          "needsClarification": false,
          "proposedAction": {
            "tool": "save_note",
            "arguments": {"title": "Test", "body": "Body"},
            "summary": "Save a note"
          }
        }
        """
        let response = try JSONDecoder().decode(
            AssistantResponse.self,
            from: Data(json.utf8)
        )
        XCTAssertEqual(response.proposedAction?.tool, "save_note")
        XCTAssertEqual(response.confidence, 0.9, accuracy: 0.001)
    }

    @MainActor
    func testActModeCreatesPendingConfirmation() async {
        let speechOutput = MockSpeechOutputService()
        let model = AppModel(
            glasses: MockGlassesService(delayNanoseconds: 0),
            provider: MockVisionProvider(delayNanoseconds: 0),
            speechInput: MockSpeechInputService(),
            speechOutput: speechOutput,
            toolExecutor: ToolExecutor(),
            inboxStore: InboxStore()
        )
        model.mode = .act
        model.question = "Save this scene."

        await model.performRun()

        XCTAssertEqual(model.state, .idle)
        XCTAssertEqual(model.pendingAction?.tool, "save_note")
        XCTAssertFalse(speechOutput.spokenTexts.isEmpty)

        await model.confirmPendingAction()
        XCTAssertNil(model.pendingAction)
        XCTAssertEqual(model.toolExecutor.notes.count, 1)
    }
}
