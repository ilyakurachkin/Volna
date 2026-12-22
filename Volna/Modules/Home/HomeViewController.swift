import Combine
import UIKit

final class HomeViewController: MusicListViewController {
    private let player: PlaybackControls
    private var playbackSubscription: AnyCancellable?
    private var progressSubscription: AnyCancellable?
    private var selection = 0
    private var queue: [Track] = []
    private var releases: [Track] = []
    private var browsing: Track?
    private var lastPlayerID: String?

    private var featured: Track? { browsing ?? player.current ?? queue.first }

    private let wave: WaveHeader = {
        WaveHeader()
    }()

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let safe = view.safeAreaInsets
        let width = tableView.bounds.width
        // При пустом каталоге оставляем место для входа или сообщения об ошибке.
        let noticeHeight: CGFloat = sections.isEmpty ? 0 : 132
        let height = max(0, tableView.bounds.height - safe.bottom - noticeHeight)
        wave.fit(width: width, availableHeight: height - safe.top, top: safe.top)
        let size = CGSize(width: width, height: height)
        if wave.frame.size != size || tableView.tableHeaderView == nil {
            wave.frame = CGRect(origin: .zero, size: size)
            tableView.tableHeaderView = wave
        }
    }

    func configureWave(for genre: Genre) {
        selection = HomeViewModel.waveGenres.firstIndex(of: genre) ?? 0
        if isViewLoaded { reload() }
    }

    override func reload() {
        releases = model.catalog.releases
        queue = HomeViewModel.waveQueue(releases, selection: selection)
        if let browsing { self.browsing = releases.first { track in track.id == browsing.id } }
        updatePlayer()
        super.reload()
        view.setNeedsLayout()
    }

    private func updatePlayer() {
        if player.current?.id != lastPlayerID || player.isPlaying {
            browsing = nil
            lastPlayerID = player.current?.id
        }
        let track = featured
        wave.display(HomeViewModel.releases(releases, movingToEnd: track))
        wave.show(track, tracks: releases, playing: player.isPlaying, liked: track.map(model.isFavorite) ?? false)
        updateProgress(player.elapsed)
    }

    private func updateProgress(_ elapsed: Double) {
        let isCurrent = featured?.id == player.current?.id
        wave.displayProgress(isCurrent ? elapsed : 0, duration: player.duration)
    }

    private func browse(_ track: Track) {
        if player.isPlaying {
            coordinator.playWave(queueStarting(with: track))
        } else {
            browsing = track
            updatePlayer()
        }
    }

    private func queueStarting(with track: Track) -> [Track] {
        guard let index = queue.firstIndex(where: { item in item.id == track.id }) else { return [track] }
        return Array(queue[index...]) + Array(queue[..<index])
    }

    init(model: MusicViewModel, coordinator: AppCoordinator, player: PlaybackControls) {
        self.player = player
        super.init(title: String(localized: "VOLNA"), model: model, coordinator: coordinator)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.contentInsetAdjustmentBehavior = .never
        tableView.isScrollEnabled = false
        tableView.bounces = false
        tableView.scrollsToTop = false
        observePlayer()
        setupActions()
    }

    private func observePlayer() {
        playbackSubscription = player.changes.sink { [weak self] in self?.updatePlayer() }
        progressSubscription = player.progress.sink { [weak self] elapsed in
            self?.updateProgress(elapsed)
        }
    }

    // MARK: - Действия на главной

    private func setupActions() {
        wave.onBrowse = { [weak self] track in self?.browse(track) }
        wave.onToggle = { [weak self] in self?.togglePlayback() }
        wave.onOpen = { [weak self] in self?.openPlayer() }
        wave.onFavorite = { [weak self] in self?.toggleFavorite() }
        wave.onShuffle = { [weak self] in self?.shuffleQueue() }
        wave.onPlay = { [weak self] track in self?.playRelease(track) }
        wave.onSearch = { [weak self] in self?.coordinator.openSearch() }
    }

    private func togglePlayback() {
        guard let track = featured else { return }
        if player.current?.id == track.id {
            player.togglePlayback()
        } else {
            playRelease(track)
        }
    }

    private func playRelease(_ track: Track) {
        coordinator.playWave(queueStarting(with: track))
    }

    private func openPlayer() {
        guard let track = featured else { return }
        if player.current?.id == track.id {
            coordinator.showPlayer()
        } else {
            coordinator.play(track, in: queueStarting(with: track))
        }
    }

    private func toggleFavorite() {
        guard let track = featured else { return }
        model.toggleFavorite(track)
    }

    private func shuffleQueue() {
        let current = featured
        var mixed = queue.filter { track in track.id != current?.id }
        mixed.shuffle()
        if let current { mixed.append(current) }
        coordinator.playWave(mixed)
    }

    override func makeSections() -> [MusicSection] {
        if model.catalog.tracks.isEmpty {
            if model.isGuest && model.cloudEnabled {
                let login = MusicRow.action(String(localized: "Sign in to your account"), String(localized: "Access your cloud library"), "person.circle") { [weak self] in
                    self?.coordinator.showAuth()
                }
                return [MusicSection(title: nil, rows: [login])]
            }
            guard !model.status.isEmpty else { return [] }
            return [MusicSection(title: nil, rows: [.notice(model.status)])]
        }

        return []
    }
}
