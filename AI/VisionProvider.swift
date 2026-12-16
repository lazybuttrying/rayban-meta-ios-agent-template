import Foundation

protocol VisionProvider: Sendable {
    func answer(mode: AssistantMode, question: String, photo: CapturedPhoto) async throws -> AssistantResponse
}

struct MockVisionProvider: VisionProvider {
    var delayNanoseconds: UInt64 = 350_000_000

    func answer(mode: AssistantMode, question: String, photo: CapturedPhoto) async throws -> AssistantResponse {
        try await Task.sleep(nanoseconds: delayNanoseconds)

        switch mode {
        case .ask:
            return AssistantResponse(
                spoken: "This is a mock scene from the template. Connect a real provider to answer about the photo.",
                detail: "Question: \(question)\nPhoto bytes: \(photo.data.count)",
                confidence: 0.72,
                needsClarification: false,
                proposedAction: nil
            )
        case .act:
            return AssistantResponse(
                spoken: "I prepared a note from this scene. Confirm on iPhone to save it.",
                detail: "The model proposed an action. The client still requires confirmation.",
                confidence: 0.84,
                needsClarification: false,
                proposedAction: ProposedAction(
                    tool: "save_note",
                    arguments: [
                        "title": "Glasses note",
                        "body": question
                    ],
                    summary: "Save a note titled Glasses note"
                )
            )
        case .describe:
            return AssistantResponse(
                spoken: "A clear path is ahead with no immediate obstacle in the mock scene.",
                detail: "Replace the mock provider with a scene description model and test with low-vision users.",
                confidence: 0.78,
                needsClarification: false,
                proposedAction: nil
            )
        case .readText:
            return AssistantResponse(
                spoken: "No readable text was found in the mock photo.",
                detail: "A real provider should return exact text first, then a short summary.",
                confidence: 0.66,
                needsClarification: false,
                proposedAction: nil
            )
        }
    }
}

struct HTTPVisionProvider: VisionProvider {
    let endpoint: URL
    var session: URLSession = .shared
    var authToken: @Sendable () async -> String? = { nil }

    private struct RequestBody: Codable {
        let mode: AssistantMode
        let question: String
        let imageBase64: String
        let locale: String
    }

    func answer(mode: AssistantMode, question: String, photo: CapturedPhoto) async throws -> AssistantResponse {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token = await authToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let body = RequestBody(
            mode: mode,
            question: question,
            imageBase64: photo.data.base64EncodedString(),
            locale: Locale.current.identifier
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw AppError.providerUnavailable("AI provider request failed.")
        }
        return try JSONDecoder().decode(AssistantResponse.self, from: data)
    }
}
