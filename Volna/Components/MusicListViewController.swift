import Combine
import UIKit

class MusicListViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let list: MusicListView = {
        MusicListView()
    }()

    var tableView: UITableView { list.table }
    let model: MusicViewModel
    unowned let coordinator: AppCoordinator
    private var subscription: AnyCancellable?
    var sections: [MusicSection] = []
    var extraTrackAction: ((Track) -> UIAction)?

    init(title: String, model: MusicViewModel, coordinator: AppCoordinator) {
        self.model = model
        self.coordinator = coordinator
        super.init(nibName: nil, bundle: nil)
        self.title = title
    }

    required init?(coder: NSCoder) { nil }

    override func loadView() { view = list }

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.dataSource = self
        tableView.delegate = self
        subscription = model.changes.sink { [weak self] in self?.reload() }
        reload()
    }

    func makeSections() -> [MusicSection] { [] }

    func reload() {
        sections = makeSections().filter { section in !section.rows.isEmpty }
        tableView.reloadData()
    }

    func numberOfSections(in tableView: UITableView) -> Int { sections.count }
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { sections[section].rows.count }
    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { sections[section].title }

    final func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch sections[indexPath.section].rows[indexPath.row] {
        case .track(let track):
            let cell = tableView.dequeue(TrackCell.self, for: indexPath)
            cell.configure(track, downloaded: model.downloads.offlineIDs.contains(track.id),
                           downloading: model.downloads.isDownloading(track), menu: trackMenu(track)) { [weak self] in
                guard let self, !self.model.downloads.offlineIDs.contains(track.id) else { return }
                self.toggleDownload(track)
            }
            return cell
        case .custom(let makeCell, _):
            return makeCell(tableView, indexPath)
        }
    }

    final func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let section = sections[indexPath.section]
        switch section.rows[indexPath.row] {
        case .track(let track):
            dismissKeyboard()
            coordinator.play(track, in: section.queue)
        case .custom(_, let onSelect):
            onSelect?()
        }
    }

    func dismissKeyboard() { view.endEditing(true) }

    // MARK: - Меню трека

    private func trackMenu(_ track: Track) -> UIMenu {
        let add = UIAction(title: String(localized: "Add to playlist"), image: UIImage(systemName: "text.badge.plus")) { [weak self] _ in
            self?.coordinator.addToPlaylist(track)
        }
        var actions = [favoriteAction(track), fileAction(track), add]
        if let extra = extraTrackAction?(track) {
            actions.append(extra)
        }
        return UIMenu(children: actions)
    }

    private func favoriteAction(_ track: Track) -> UIAction {
        let liked = model.isFavorite(track)
        let title = liked ? String(localized: "Remove from favorites") : String(localized: "Add to favorites")
        let icon = liked ? "heart.slash" : "heart"
        return UIAction(title: title, image: UIImage(systemName: icon)) { [weak self] _ in
            self?.model.toggleFavorite(track)
        }
    }

    private func fileAction(_ track: Track) -> UIAction {
        let downloaded = model.downloads.offlineIDs.contains(track.id)
        if track.audio.isEmpty && !downloaded {
            return UIAction(title: String(localized: "Choose MP3"), image: UIImage(systemName: "folder")) { [weak self] _ in
                self?.coordinator.play(track, in: [track])
            }
        }

        let busy = model.downloads.isDownloading(track)
        let title: String
        if busy {
            title = String(localized: "Downloading…")
        } else if downloaded {
            title = String(localized: "Remove download")
        } else {
            title = String(localized: "Download")
        }
        let icon = downloaded ? "trash" : "arrow.down.circle"
        return UIAction(title: title, image: UIImage(systemName: icon), attributes: busy ? .disabled : []) { [weak self] _ in
            self?.toggleDownload(track)
        }
    }

    private func toggleDownload(_ track: Track) {
        Task {
            do {
                try await model.toggleDownload(track)
            } catch {
                coordinator.showError(error)
            }
        }
    }

    // MARK: - Секции списка

    func trackSection(_ title: String, _ tracks: [Track], empty: String? = nil) -> MusicSection {
        if tracks.isEmpty, let empty {
            return MusicSection(title: title, rows: [.notice(empty)])
        }
        return MusicSection(title: title, rows: tracks.map(MusicRow.track))
    }

    func genreSection() -> MusicSection {
        let genres = model.catalog.genres
        return MusicSection(title: nil, rows: [.genres(genres) { [weak self] genre in
            guard let self else { return }
            self.coordinator.showGenre(genre)
        }])
    }

    func albumRows(_ albums: [Album]) -> [MusicRow] {
        albums.map { album in
            .cover(album.title, album.artist, album.cover) { [weak self] in self?.coordinator.showAlbum(album) }
        }
    }

    func bandRows(_ bands: [Artist]) -> [MusicRow] {
        bands.map { band in
            let cover = model.catalog.tracks(by: band).first
            return .cover(band.name, Genre.name(band.genre), cover) { [weak self] in self?.coordinator.showArtist(band) }
        }
    }

}
