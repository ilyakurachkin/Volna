import UIKit

final class HomeViewController: MusicListViewController {
    private let refresh: UIRefreshControl = {
        UIRefreshControl()
    }()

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
        let size = CGSize(width: tableView.bounds.width, height: min(755, max(604, view.bounds.height * 0.79)))
        if wave.frame.size != size {
            wave.frame = CGRect(origin: .zero, size: size)
            tableView.tableHeaderView = wave
        }
        let top = tableView.contentInset.top - tableView.adjustedContentInset.top
        if tableView.contentInset.top != top { tableView.contentInset.top = top }
    }

    func configureWave(for genre: Genre) {
        wave.configure(for: genre)
    }

    override func reload() {
        wave.display(model.catalog.releases)
        super.reload()
    }

    init(model: MusicViewModel, coordinator: AppCoordinator) {
        super.init(title: String(localized: "VOLNA"), model: model, coordinator: coordinator)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.delaysContentTouches = false
        wave.onStyleChange = { [weak self] queue in
            self?.coordinator.playWave(queue)
        }
        wave.onPlay = { [weak self] track, queue in
            self?.coordinator.play(track, in: queue)
        }
        wave.onSearch = { [weak self] in self?.coordinator.openSearch() }
        wave.onReleases = { [weak self] in
            guard let self else { return }
            self.coordinator.show(String(localized: "New releases"), tracks: self.model.catalog.releases)
        }
        refresh.addTarget(self, action: #selector(refreshCatalog), for: .valueChanged)
        tableView.refreshControl = refresh
    }

    @objc private func refreshCatalog() {
        model.refresh()
        tableView.refreshControl?.endRefreshing()
    }

    override func makeSections() -> [MusicSection] {
        if model.catalog.tracks.isEmpty {
            if model.isGuest && model.cloudEnabled {
                let login = MusicRow.action(String(localized: "Sign in to your account"), String(localized: "Access your cloud library"), "person.circle") { [weak self] in
                    self?.coordinator.showAuth()
                }
                return [genreSection(), MusicSection(title: nil, rows: [login])]
            }
            guard !model.status.isEmpty else { return [genreSection()] }
            return [genreSection(), MusicSection(title: nil, rows: [.notice(model.status)])]
        }

        let selections = model.catalog.playlists.map { playlist in
            MusicRow.action(playlist.displayTitle, playlist.displayDescription, "music.note.list") { [weak self] in
                self?.coordinator.showPlaylist(playlist, editable: false)
            }
        }
        let home = HomeViewModel(catalog: model.catalog, recent: model.recent)
        return [
            genreSection(),
            trackSection(String(localized: "On repeat"), home.replay, empty: String(localized: "Tracks from the catalog will appear here.")),
            trackSection(String(localized: "Recently played"), home.history, empty: String(localized: "Play a track to start your listening history.")),
            trackSection(home.recommendationTitle, home.recommendations),
            MusicSection(title: String(localized: "Bands"), rows: bandRows(home.bands)),
            MusicSection(title: String(localized: "Collections"), rows: selections)
        ]
    }
}
