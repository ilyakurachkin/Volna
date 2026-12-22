import UIKit

final class CollectionsViewController: MusicListViewController {
    override func makeSections() -> [MusicSection] {
        let selections = model.catalog.playlists.map { playlist in
            MusicRow.action(playlist.displayTitle, playlist.displayDescription, "music.note.list") { [weak self] in
                self?.coordinator.showPlaylist(playlist, editable: false)
            }
        }
        let home = HomeViewModel(catalog: model.catalog, recent: model.recent)
        return [
            trackSection(String(localized: "On repeat"), home.replay, empty: String(localized: "Tracks from the catalog will appear here.")),
            trackSection(String(localized: "Recently played"), home.history, empty: String(localized: "Play a track to start your listening history.")),
            trackSection(home.recommendationTitle, home.recommendations),
            MusicSection(title: String(localized: "Bands"), rows: bandRows(home.bands)),
            MusicSection(title: String(localized: "Collections"), rows: selections)
        ]
    }
}
