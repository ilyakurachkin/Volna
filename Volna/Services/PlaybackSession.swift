import AVFoundation

@MainActor
final class PlaybackSession {
    private var pending: Task<Void, Error>?

    func activate() async throws {
        try await enqueue(active: true).value
    }

    func deactivate() {
        _ = enqueue(active: false)
    }

    private func enqueue(active: Bool) -> Task<Void, Error> {
        // Ждём завершения предыдущей команды перед сменой состояния аудиосессии.
        let previous = pending
        let operation = Task.detached(priority: .userInitiated) {
            _ = await previous?.result
            let session = AVAudioSession.sharedInstance()
            if active {
                try session.setCategory(.playback, mode: .default)
            }
            if #available(iOS 27.0, *) {
                let success: Bool
                if active {
                    success = try await session.activate(options: [])
                } else {
                    success = try await session.deactivate(options: [.notifyOthersOnDeactivation])
                }
                guard success else { throw DataError.media }
            } else {
                try session.setActive(active, options: active ? [] : [.notifyOthersOnDeactivation])
            }
        }
        pending = operation
        return operation
    }
}
