import Foundation
import LoungeCore

/// One WebSocket to `/v1/sessions/:id/ws`. A dropped socket stays down until the caller opens another.
/// Server ping frames (about every 15s) are control frames; URLSession answers them, and they never arrive as text.
@MainActor
public final class SessionSocket {
    private var task: URLSessionWebSocketTask?
    private var session: URLSession?
    private var generation = 0

    public init() {}

    public func connect(
        url: URL,
        accessToken: String,
        onText: @escaping @MainActor (String) -> Void,
        onClose: @escaping @MainActor () -> Void
    ) {
        close()
        generation += 1
        let generation = generation
        var request = URLRequest(url: url)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        let session = URLSession(configuration: .default)
        let task = session.webSocketTask(with: request)
        self.session = session
        self.task = task
        task.resume()
        Task { [weak self] in
            await self?.read(task, generation: generation, onText: onText, onClose: onClose)
        }
    }

    public func send(_ message: ClientMessage) {
        guard let task, let data = try? LiveCoding.encoder().encode(message),
              let text = String(data: data, encoding: .utf8) else { return }
        task.send(.string(text)) { _ in }
    }

    public func close() {
        generation += 1
        task?.cancel(with: .goingAway, reason: nil)
        task = nil
        session?.invalidateAndCancel()
        session = nil
    }

    private func read(
        _ task: URLSessionWebSocketTask,
        generation: Int,
        onText: @escaping @MainActor (String) -> Void,
        onClose: @escaping @MainActor () -> Void
    ) async {
        while self.generation == generation {
            do {
                let message = try await task.receive()
                guard self.generation == generation else { return }
                switch message {
                case .string(let text):
                    onText(text)
                case .data(let data):
                    if let text = String(data: data, encoding: .utf8) {
                        onText(text)
                    }
                @unknown default:
                    break
                }
            } catch {
                guard self.generation == generation else { return }
                onClose()
                return
            }
        }
    }
}
