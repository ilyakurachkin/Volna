import UIKit

final class UserPlaylistsViewController: MusicListViewController {
    override func makeSections() -> [MusicSection] {
        let create = MusicRow.action(String(localized: "Create playlist"), nil, "plus.circle") { [weak self] in
            self?.coordinator.createPlaylist()
        }
        let playlists = model.library.playlists.map { playlist in
            MusicRow.action(playlist.title, String(format: String(localized: "Tracks: %d"), playlist.trackIDs.count), "music.note.list") { [weak self] in
                self?.coordinator.showPlaylist(playlist, editable: true)
            }
        }
        return [
            MusicSection(title: nil, rows: [create] + playlists)
        ]
    }

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard indexPath.section == 0, indexPath.row > 0,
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
}
