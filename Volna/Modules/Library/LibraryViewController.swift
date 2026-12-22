import SnapKit
import UIKit

final class LibraryViewController: MusicListViewController {
    init(model: MusicViewModel, coordinator: AppCoordinator) {
        super.init(title: String(localized: "Library"), model: model, coordinator: coordinator)
    }

    required init?(coder: NSCoder) { nil }

    private let header: LibraryHeader = {
        LibraryHeader(frame: CGRect(x: 0, y: 0, width: 390, height: 440))
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.tableHeaderView = header
        tableView.sectionHeaderHeight = .leastNormalMagnitude
        setupActions()
    }

    private func setupActions() {
        header.search.addTarget(self, action: #selector(openSearch), for: .touchUpInside)
        header.create.addTarget(self, action: #selector(createPlaylist), for: .touchUpInside)
        header.favorites.addTarget(self, action: #selector(openFavorites), for: .touchUpInside)
        header.downloads.addTarget(self, action: #selector(openDownloads), for: .touchUpInside)
        header.collections.addTarget(self, action: #selector(openCollections), for: .touchUpInside)
        header.history.addTarget(self, action: #selector(openHistory), for: .touchUpInside)
        header.playlists.addTarget(self, action: #selector(openPlaylists), for: .touchUpInside)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    override func makeSections() -> [MusicSection] {
        header.display(model.library.playlists) { [weak self] playlist in
            self?.coordinator.showPlaylist(playlist, editable: true)
        }
        let rows = model.recent.prefix(3).map(MusicRow.track)
        let empty = MusicRow.notice(String(localized: "Play a track to start your listening history."))
        return [MusicSection(title: nil, rows: rows.isEmpty ? [empty] : rows)]
    }

    // MARK: - Переходы из медиатеки

    @objc private func openSearch() {
        coordinator.openSearch()
    }

    @objc private func createPlaylist() {
        coordinator.createPlaylist()
    }

    @objc private func openFavorites() {
        openCollection(String(localized: "Favorite tracks"),
                       empty: String(localized: "Tap the heart in the player to add a track.")) { model in
            model.favorites
        }
    }

    @objc private func openDownloads() {
        openCollection(String(localized: "Downloads"),
                       empty: String(localized: "Use the menu next to a track to download it.")) { model in
            model.offline
        }
    }

    @objc private func openHistory() {
        openCollection(String(localized: "History"),
                       empty: String(localized: "Play a track to start your listening history.")) { model in
            model.recent
        }
    }

    @objc private func openPlaylists() {
        let screen = UserPlaylistsViewController(title: String(localized: "My playlists"),
                                                 model: model, coordinator: coordinator)
        navigationController?.pushViewController(screen, animated: true)
    }

    @objc private func openCollections() {
        let screen = CollectionsViewController(title: String(localized: "Collections"),
                                               model: model, coordinator: coordinator)
        navigationController?.pushViewController(screen, animated: true)
    }

    private func openCollection(_ title: String, empty: String, tracks: @escaping (MusicViewModel) -> [Track]) {
        let detail = DetailViewController(title: title, model: model, coordinator: coordinator) { model in
            let rows = tracks(model).map(MusicRow.track)
            return [MusicSection(title: nil, rows: rows.isEmpty ? [.notice(empty)] : rows)]
        }
        navigationController?.pushViewController(detail, animated: true)
    }
}
