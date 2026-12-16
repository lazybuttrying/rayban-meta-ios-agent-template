import Foundation

enum GlassesConnectionState: String, Sendable {
    case disconnected
    case connecting
    case connected
    case unavailable

    var label: String {
        switch self {
        case .disconnected: return "Disconnected"
        case .connecting: return "Connecting"
        case .connected: return "Connected"
        case .unavailable: return "Unavailable"
        }
    }
}

protocol GlassesService: Sendable {
    func connectionState() async -> GlassesConnectionState
    func capturePhoto() async throws -> CapturedPhoto
}

struct MockGlassesService: GlassesService {
    var delayNanoseconds: UInt64 = 250_000_000

    func connectionState() async -> GlassesConnectionState {
        .connected
    }

    func capturePhoto() async throws -> CapturedPhoto {
        try await Task.sleep(nanoseconds: delayNanoseconds)
        let pngBase64 = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII="
        let data = Data(base64Encoded: pngBase64) ?? Data()
        return CapturedPhoto(data: data, capturedAt: Date())
    }
}
