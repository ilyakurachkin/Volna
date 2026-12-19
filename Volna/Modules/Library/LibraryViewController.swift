import UIKit

final class LibraryViewController: MusicListViewController {
    init(model: MusicViewModel, coordinator: AppCoordinator) {
        super.init(title: String(localized: "Library"), model: model, coordinator: coordinator)
    }

    required init?(coder: NSCoder) { nil }

    override func makeSections() -> [MusicSection] {
        let rows: [MusicRow] = [
            .action(String(localized: "Favorite tracks"), String(model.favorites.count), "heart") { [weak self] in
                self?.openCollection(String(localized: "Favorite tracks"), empty: String(localized: "Tap the heart in the player to add a track.")) { library in library.favorites }
            },
            .action(String(localized: "Downloads"), String(model.offline.count), "arrow.down.circle") { [weak self] in
                self?.openCollection(String(localized: "Downloads"), empty: String(localized: "Use the menu next to a track to download it.")) { library in library.offline }
            },
            .action(String(localized: "History"), String(model.recent.count), "clock.arrow.circlepath") { [weak self] in
                self?.openCollection(String(localized: "History"), empty: String(localized: "Play a track to start your listening history.")) { library in library.recent }
            }
        ]
        let create = MusicRow.action(String(localized: "Create playlist"), nil, "plus.circle") { [weak self] in
            self?.coordinator.createPlaylist()
        }
        let playlists = model.library.playlists.map { playlist in
            MusicRow.action(playlist.title, String(format: String(localized: "Tracks: %d"), playlist.trackIDs.count), "music.note.list") { [weak self] in
                self?.coordinator.showPlaylist(playlist, editable: true)
            }
        }
        return [
            MusicSection(title: nil, rows: rows),
            MusicSection(title: String(localized: "My playlists"), rows: [create] + playlists)
        ]
    }

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard indexPath.section == 1, indexPath.row > 0,
              model.library.playlists.indices.contains(indexPath.row - 1) else { return nil }
        let playlist = model.library.playlists[indexPath.row - 1]
        let action = UIContextualAction(style: .destructive, title: String(localized: "Delete")) { [weak self] _, _, done in
            done(true)
            self?.coordinator.deletePlaylist(playlist)
        }
        let configuration = UISwipeActionsConfiguration(actions: [action])
        configuration.performsFirstActionWithFullSwipe = false
        return configuration
    }

    private func openCollection(_ title: String, empty: String, tracks: @escaping (MusicViewModel) -> [Track]) {
        let detail = DetailViewController(title: title, model: model, coordinator: coordinator) { model in
            let rows = tracks(model).map(MusicRow.track)
            return [MusicSection(title: nil, rows: rows.isEmpty ? [.notice(empty)] : rows)]
        }
        navigationController?.pushViewController(detail, animated: true)
    }
}
