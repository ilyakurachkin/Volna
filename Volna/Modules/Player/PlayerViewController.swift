import Combine
import UIKit

final class PlayerViewController: UIViewController {
    private let model: FavoriteTracks
    private let screen: PlayerView = {
        PlayerView()
    }()

    private let player: PlaybackControls
    private var displayedQueue: [Track] = []
    private var displayedID: String?
    private var subscriptions = Set<AnyCancellable>()

    init(model: FavoriteTracks, player: PlaybackControls) {
        self.player = player
        self.model = model
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func loadView() { view = screen }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupActions()
        observePlayer()
        render()
    }

    private func setupActions() {
        screen.onClose = { [weak self] in self?.dismiss(animated: true) }
        screen.onPlay = { [weak self] in self?.player.togglePlayback() }
        screen.onPrevious = { [weak self] in self?.player.previous() }
        screen.onSwipeToPrevious = { [weak self] in self?.player.previousTrack() }
        screen.onNext = { [weak self] in self?.player.next() }
        screen.onShuffle = { [weak self] in self?.player.toggleShuffle() }
        screen.onRepeat = { [weak self] in self?.player.cycleRepeat() }
        screen.onFavorite = { [weak self] in
            guard let self, let track = self.player.current else { return }
            self.model.toggleFavorite(track)
        }
        screen.onSelectTrack = { [weak self] track in self?.player.selectQueuedTrack(track) }
        screen.onSeek = { [weak self] time in self?.player.scrub(to: time) }
    }

    private func observePlayer() {
        player.changes.sink { [weak self] in self?.render() }.store(in: &subscriptions)
        player.progress.sink { [weak self] seconds in self?.renderProgress(seconds) }.store(in: &subscriptions)
        model.changes.sink { [weak self] in self?.render() }.store(in: &subscriptions)
    }

    private func render() {
        guard let track = player.current else { return }
        if displayedID != track.id || displayedQueue != player.orderedTracks {
            displayedID = track.id
            displayedQueue = player.orderedTracks
            screen.displayQueue(displayedQueue, current: track)
        }
        screen.display(track: track, liked: model.isFavorite(track), playing: player.isPlaying,
                       shuffled: player.shuffled, repeatMode: player.repeatMode)
        renderProgress(player.elapsed)
    }

    private func renderProgress(_ elapsed: Double) {
        screen.displayProgress(elapsed, duration: player.duration, isLoading: player.isLoading)
    }
}
