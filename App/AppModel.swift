import Foundation

@MainActor
final class AppModel: ObservableObject {
    @Published var mode: AssistantMode = .ask {
        didSet {
            if question.isEmpty || AssistantMode.allCases.map(\.defaultQuestion).contains(question) {
                question = mode.defaultQuestion
            }
        }
    }
    @Published var question: String = AssistantMode.ask.defaultQuestion
    @Published private(set) var state: RunState = .idle
    @Published private(set) var connectionState: GlassesConnectionState = .disconnected
    @Published private(set) var lastResponse: AssistantResponse?
    @Published private(set) var pendingAction: ProposedAction?
    @Published private(set) var history: [HistoryRecord] = []
    @Published var storePhotosInHistory: Bool = false
    @Published var confirmLocalWrites: Bool = true
    @Published var speechRate: Float = 0.5

    let toolExecutor: ToolExecutor
    let inboxStore: InboxStore

    private let glasses: any GlassesService
    private let provider: any VisionProvider
    private let speechInput: any SpeechInputService
    private let speechOutput: any SpeechOutputService
    private var runTask: Task<Void, Never>?

    init(
        glasses: any GlassesService = MockGlassesService(),
        provider: any VisionProvider = MockVisionProvider(),
        speechInput: any SpeechInputService = MockSpeechInputService(),
        speechOutput: any SpeechOutputService = SystemSpeechOutputService(),
        toolExecutor: ToolExecutor = ToolExecutor(),
        inboxStore: InboxStore = .shared
    ) {
        self.glasses = glasses
        self.provider = provider
        self.speechInput = speechInput
        self.speechOutput = speechOutput
        self.toolExecutor = toolExecutor
        self.inboxStore = inboxStore
        loadHistory()
    }

    func refreshConnection() async {
        connectionState = await glasses.connectionState()
    }

    func startRun() {
        if state.isRunning {
            cancelRun()
            return
        }
        runTask = Task { [weak self] in
            await self?.performRun()
        }
    }

    func cancelRun() {
        runTask?.cancel()
        runTask = nil
        speechOutput.stop()
        state = .idle
    }

    func performRun() async {
        pendingAction = nil
        do {
            state = .listening
            let trimmedQuestion = question.trimmingCharacters(in: .whitespacesAndNewlines)
            let finalQuestion: String
            if trimmedQuestion.isEmpty {
                finalQuestion = try await speechInput.listen(timeoutSeconds: 8)
                question = finalQuestion
            } else {
                finalQuestion = trimmedQuestion
            }

            state = .capturing
            let photo = try await glasses.capturePhoto()

            state = .thinking
            let response = try await provider.answer(
                mode: mode,
                question: finalQuestion,
                photo: photo
            )
            let spoken = TextTrimming.spokenAnswer(response.spoken)
            let normalized = AssistantResponse(
                spoken: spoken,
                detail: response.detail,
                confidence: response.confidence,
                needsClarification: response.needsClarification,
                proposedAction: response.proposedAction
            )
            lastResponse = normalized
            appendHistory(question: finalQuestion, response: normalized, photo: photo)

            state = .speaking
            speechOutput.speak(spoken, rate: speechRate)

            if let action = normalized.proposedAction {
                try await handleProposedAction(action)
            }

            state = .idle
        } catch is CancellationError {
            state = .idle
        } catch {
            let message = (error as? LocalizedError)?.errorDescription ?? "Something went wrong."
            state = .failed(message)
            speechOutput.speak(message, rate: speechRate)
        }
    }

    func confirmPendingAction() async {
        guard let action = pendingAction else { return }
        pendingAction = nil
        do {
            let result = try await toolExecutor.execute(action)
            speechOutput.speak(result, rate: speechRate)
        } catch {
            let message = (error as? LocalizedError)?.errorDescription ?? "Action failed."
            state = .failed(message)
            speechOutput.speak(message, rate: speechRate)
        }
    }

    func rejectPendingAction() {
        pendingAction = nil
        speechOutput.speak("Action cancelled.", rate: speechRate)
    }

    func speakInboxDigest() {
        speechOutput.speak(inboxStore.spokenDigest(), rate: speechRate)
    }

    func deleteHistoryRecord(_ record: HistoryRecord) {
        history.removeAll { $0.id == record.id }
        if let fileName = record.photoFileName {
            try? FileManager.default.removeItem(at: photoURL(fileName: fileName))
        }
        saveHistory()
    }

    func clearHistory() {
        for record in history {
            if let fileName = record.photoFileName {
                try? FileManager.default.removeItem(at: photoURL(fileName: fileName))
            }
        }
        history = []
        saveHistory()
    }

    private func handleProposedAction(_ action: ProposedAction) async throws {
        guard let definition = ToolCatalog.definition(named: action.tool) else {
            throw AppError.unknownTool(action.tool)
        }
        guard ConfirmationPolicy.canExecute(definition) else {
            throw AppError.actionRejected
        }

        if ConfirmationPolicy.requiresConfirmation(
            for: definition,
            confirmLocalWrites: confirmLocalWrites
        ) {
            pendingAction = action
        } else {
            let result = try await toolExecutor.execute(action)
            speechOutput.speak(result, rate: speechRate)
        }
    }

    private func appendHistory(question: String, response: AssistantResponse, photo: CapturedPhoto) {
        var photoFileName: String?
        if storePhotosInHistory {
            let fileName = "\(UUID().uuidString).jpg"
            do {
                try photo.data.write(to: photoURL(fileName: fileName), options: [.atomic])
                photoFileName = fileName
            } catch {
                photoFileName = nil
            }
        }

        let record = HistoryRecord(
            id: UUID(),
            createdAt: Date(),
            mode: mode,
            question: question,
            spoken: response.spoken,
            detail: response.detail,
            photoFileName: photoFileName
        )
        history.insert(record, at: 0)
        saveHistory()
    }

    private var historyURL: URL {
        documentsURL.appendingPathComponent("history.json")
    }

    private var documentsURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    private func photoURL(fileName: String) -> URL {
        documentsURL.appendingPathComponent(fileName)
    }

    private func loadHistory() {
        guard let data = try? Data(contentsOf: historyURL),
              let decoded = try? JSONDecoder().decode([HistoryRecord].self, from: data) else {
            history = []
            return
        }
        history = decoded
    }

    private func saveHistory() {
        guard let data = try? JSONEncoder().encode(history) else { return }
        try? data.write(to: historyURL, options: [.atomic])
    }
}
