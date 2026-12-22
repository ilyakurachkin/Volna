import UIKit

final class SearchViewController: MusicListViewController, UISearchBarDelegate, UIGestureRecognizerDelegate {
    private let searchHeader: SearchHeaderView = {
        SearchHeaderView(frame: CGRect(x: 0, y: 0, width: 0, height: 54))
    }()

    private var selectedGenre = Genre.thrash.title
    private var genreTracks: [Track] = []

    private var searchBar: UISearchBar { searchHeader.field }

    init(model: MusicViewModel, coordinator: AppCoordinator) {
        super.init(title: String(localized: "Search"), model: model, coordinator: coordinator)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        searchBar.delegate = self
        let tap = UITapGestureRecognizer(target: self, action: #selector(closeKeyboard))
        tap.cancelsTouchesInView = false
        tap.delegate = self
        view.addGestureRecognizer(tap)
        tableView.tableHeaderView = searchHeader
    }

    func focusSearch() {
        loadViewIfNeeded()
        searchBar.becomeFirstResponder()
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) { reload() }
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) { dismissKeyboard() }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        searchBar.searchTextField.isFirstResponder && !searchHeader.bounds.contains(touch.location(in: searchHeader))
    }

    @objc private func closeKeyboard() { dismissKeyboard() }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        dismissKeyboard()
    }

    override func makeSections() -> [MusicSection] {
        let search = SearchViewModel(catalog: model.catalog, text: searchBar.text)
        if !search.query.isEmpty {
            return searchResults(search)
        }

        return [
            genreSection(),
            MusicSection(title: String(localized: "New albums"), rows: albumRows(Array(model.catalog.albums.prefix(5)))),
            MusicSection(title: String(localized: "Bands"), rows: bandRows(model.catalog.bands)),
            trackSection(String(localized: "Chart"), Array(model.catalog.chart.prefix(5)), empty: String(localized: "The chart will appear once the catalog loads."))
        ]
    }

    // Обновляем только пример трека, чтобы не прерывать анимацию карточек.
    func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        guard let cell = cell as? MusicGenreCell else { return }
        cell.onSelection = { [weak self, weak cell] genre in
            guard let self else { return }
            if self.selectedGenre != genre { self.dismissKeyboard() }
            self.selectedGenre = genre
            let search = SearchViewModel(catalog: self.model.catalog, text: nil)
            self.genreTracks = search.tracks(in: genre)
            cell?.display(self.genreTracks.first)
        }
        cell.onPlay = { [weak self] in
            guard let self, let track = self.genreTracks.first else { return }
            self.dismissKeyboard()
            self.coordinator.play(track, in: self.genreTracks)
        }
        cell.restore(selectedGenre)
    }

    private func searchResults(_ search: SearchViewModel) -> [MusicSection] {
        let rows = search.suggestions.map { value in
            MusicRow.action(value, nil, "arrow.up.left") { [weak self] in
                self?.searchBar.text = value
                self?.dismissKeyboard()
                self?.reload()
            }
        }
        let tracks = search.tracks
        let bands = search.bands
        let albums = search.albums
        let hasResults = !tracks.isEmpty || !bands.isEmpty || !albums.isEmpty
        return [
            MusicSection(title: String(localized: "Suggestions"), rows: rows),
            trackSection(String(localized: "Results"), tracks, empty: hasResults ? nil : String(localized: "No results for this search.")),
            MusicSection(title: String(localized: "Bands"), rows: bandRows(bands)),
            MusicSection(title: String(localized: "Albums"), rows: albumRows(albums))
        ]
    }
}
