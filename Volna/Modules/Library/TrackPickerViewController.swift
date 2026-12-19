import UIKit

final class TrackPickerViewController: MusicListViewController, UISearchBarDelegate {
    private let playlist: Playlist
    private var selectedIDs: [String] = []

    private let searchBar: UISearchBar = {
        let bar = UISearchBar()
        bar.placeholder = String(localized: "Track, band, album or genre")
        bar.searchBarStyle = .minimal
        bar.sizeToFit()
        return bar
    }()

    private lazy var addButton: UIBarButtonItem = {
        let button = UIBarButtonItem(title: String(localized: "Add tracks"), style: .done,
                                     target: self, action: #selector(save))
        button.isEnabled = false
        return button
    }()

    init(playlist: Playlist, model: MusicViewModel, coordinator: AppCoordinator) {
        self.playlist = playlist
        super.init(title: playlist.title, model: model, coordinator: coordinator)
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.rightBarButtonItem = addButton
        searchBar.delegate = self
        tableView.tableHeaderView = searchBar
    }

    override func makeSections() -> [MusicSection] {
        let available = model.availableTracks(for: playlist, query: "")
        let ids = Set(available.map(\.id))
        selectedIDs.removeAll { id in !ids.contains(id) }
        updateButton()
        let query = searchBar.text ?? ""
        let tracks = query.isEmpty ? available : model.availableTracks(for: playlist, query: query)
        let empty: String
        if model.catalog.tracks.isEmpty {
            empty = model.status.isEmpty ? String(localized: "No tracks in the catalog yet") : model.status
        } else if available.isEmpty {
            empty = String(localized: "All tracks are already in this playlist.")
        } else {
            empty = String(localized: "No results for this search.")
        }
        let rows = tracks.map { track in
            MusicRow.choice(track, checked: selectedIDs.contains(track.id)) { [weak self] in
                self?.toggle(track)
            }
        }
        return [MusicSection(title: nil, rows: rows.isEmpty ? [.notice(empty)] : rows)]
    }

    private func toggle(_ track: Track) {
        if let index = selectedIDs.firstIndex(of: track.id) {
            selectedIDs.remove(at: index)
        } else {
            selectedIDs.append(track.id)
        }
        reload()
    }

    private func updateButton() {
        addButton.isEnabled = !selectedIDs.isEmpty
        if selectedIDs.isEmpty {
            addButton.title = String(localized: "Add tracks")
        } else {
            addButton.title = String(format: String(localized: "Add (%d)"), selectedIDs.count)
        }
    }

    @objc private func save() {
        model.addTracks(selectedIDs, to: playlist)
        navigationController?.popViewController(animated: true)
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) { reload() }
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) { searchBar.resignFirstResponder() }
}
