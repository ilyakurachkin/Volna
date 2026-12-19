import Combine
import MediaPlayer
import UIKit

@MainActor
final class NowPlayingService {
    private let player: AudioPlayerService
    private let center = MPNowPlayingInfoCenter.default()
    private let commands = MPRemoteCommandCenter.shared()
    private var handlers: [(MPRemoteCommand, Any)] = []
    private var subscription: AnyCancellable?
    private var artwork: MPMediaItemArtwork?
    private var trackID: String?
    private var coverTask: Task<Void, Never>?

    init(player: AudioPlayerService) {
        self.player = player
        subscription = player.changes.sink { [weak self] in self?.update() }
    }

    deinit {
        coverTask?.cancel()
        for (command, token) in handlers { command.removeTarget(token) }
    }

    private func update() {
        guard let track = player.current else {
            guard trackID != nil else { return }
            coverTask?.cancel()
            trackID = nil
            artwork = nil
            center.nowPlayingInfo = nil
            for (command, token) in handlers { command.removeTarget(token) }
            handlers.removeAll()
            return
        }

        if handlers.isEmpty { setupCommands() }
        if track.id != trackID {
            trackID = track.id
            loadCover(for: track)
        }
        commands.nextTrackCommand.isEnabled = player.canAdvance
        commands.changePlaybackPositionCommand.isEnabled = !player.isLoading && player.duration > 0
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: track.title,
            MPMediaItemPropertyArtist: track.artist,
            MPMediaItemPropertyAlbumTitle: track.album,
            MPMediaItemPropertyPlaybackDuration: player.duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: player.elapsed,
            MPNowPlayingInfoPropertyPlaybackRate: player.playbackRate,
            MPNowPlayingInfoPropertyDefaultPlaybackRate: 1.0,
            MPNowPlayingInfoPropertyPlaybackQueueCount: player.orderedTracks.count,
            MPNowPlayingInfoPropertyPlaybackQueueIndex: player.currentIndex
        ]
        if let artwork { info[MPMediaItemPropertyArtwork] = artwork }
        center.nowPlayingInfo = info
    }

    private func loadCover(for track: Track) {
        coverTask?.cancel()
        artwork = nil
        coverTask = Task { [weak self] in
            guard let image = await ArtworkLoader.image(for: track),
                  !Task.isCancelled, let self, self.trackID == track.id else { return }
            self.artwork = MPMediaItemArtwork(boundsSize: image.size) { _ in image }
            self.update()
        }
    }

    private func setupCommands() {
        bind(commands.playCommand) { player in
            if !player.isPlaying { player.togglePlayback() }
        }
        bind(commands.pauseCommand) { player in
            if player.isPlaying { player.togglePlayback() }
        }
        bind(commands.togglePlayPauseCommand) { player in player.togglePlayback() }
        bind(commands.nextTrackCommand) { player in player.next() }
        bind(commands.previousTrackCommand) { player in player.previous() }
        let seek = commands.changePlaybackPositionCommand
        let token = seek.addTarget { [weak player] event in
            guard let seconds = (event as? MPChangePlaybackPositionCommandEvent)?.positionTime,
                  seconds.isFinite else { return .commandFailed }
            Task { @MainActor in player?.seek(to: seconds) }
            return .success
        }
        handlers.append((seek, token))
    }

    private func bind(_ command: MPRemoteCommand, action: @escaping @MainActor (AudioPlayerService) -> Void) {
        command.isEnabled = true
        let token = command.addTarget { [weak player] _ in
            guard let player else { return .noSuchContent }
            Task { @MainActor in action(player) }
            return .success
        }
        handlers.append((command, token))
    }
}
