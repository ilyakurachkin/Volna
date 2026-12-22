import Combine
import UIKit

final class PlayerViewController: UIViewController {
    private var dismissal: UIPercentDrivenInteractiveTransition?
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
        screen.onPullDown = { [weak self] pan in self?.pullDown(pan) }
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

// MARK: - Сворачивание плеера

extension PlayerViewController: UIViewControllerTransitioningDelegate {
    private func pullDown(_ pan: UIPanGestureRecognizer) {
        guard let window = view.window else { return }
        let progress = min(1, max(0, pan.translation(in: window).y / view.bounds.height))
        switch pan.state {
        case .began:
            guard !isBeingDismissed, !isBeingPresented else { return }
            dismissal = UIPercentDrivenInteractiveTransition()
            dismissal?.completionCurve = .easeOut
            dismiss(animated: true)
        case .changed:
            dismissal?.update(progress)
        case .ended:
            let speed = pan.velocity(in: window).y
            if speed > 720 || (progress > 0.25 && speed > -350) {
                dismissal?.finish()
            } else {
                dismissal?.cancel()
            }
            dismissal = nil
        case .cancelled, .failed:
            dismissal?.cancel()
            dismissal = nil
        default: break
        }
    }

    func animationController(forDismissed dismissed: UIViewController) -> UIViewControllerAnimatedTransitioning? {
        PlayerDismissAnimation()
    }

    func interactionControllerForDismissal(using animator: UIViewControllerAnimatedTransitioning) -> UIViewControllerInteractiveTransitioning? {
        dismissal
    }
}

private final class PlayerDismissAnimation: NSObject, UIViewControllerAnimatedTransitioning {
    func transitionDuration(using transitionContext: UIViewControllerContextTransitioning?) -> TimeInterval {
        0.32
    }

    func animateTransition(using context: UIViewControllerContextTransitioning) {
        guard let player = context.view(forKey: .from), let home = context.view(forKey: .to),
              let destination = context.viewController(forKey: .to) else {
            context.completeTransition(false)
            return
        }
        let container = context.containerView
        home.frame = context.finalFrame(for: destination)
        container.insertSubview(home, belowSubview: player)
        UIView.animate(withDuration: transitionDuration(using: context), delay: 0, options: .curveLinear) {
            player.transform = CGAffineTransform(translationX: 0, y: container.bounds.height)
        } completion: { _ in
            let cancelled = context.transitionWasCancelled
            if cancelled { home.removeFromSuperview() }
            context.completeTransition(!cancelled)
            player.transform = .identity
        }
    }
}
