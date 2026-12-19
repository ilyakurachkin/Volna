import UIKit

final class SearchViewController: MusicListViewController, UISearchBarDelegate {
    private let searchHeader: SearchHeaderView = {
        SearchHeaderView(frame: CGRect(x: 0, y: 0, width: 0, height: 54))
    }()

    private var searchBar: UISearchBar { searchHeader.field }

    init(model: MusicViewModel, coordinator: AppCoordinator) {
        super.init(title: String(localized: "Search"), model: model, coordinator: coordinator)
    }

    required init?(coder: NSCoder) { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        searchBar.delegate = self
        tableView.tableHeaderView = searchHeader
    }

    func focusSearch() {
        loadViewIfNeeded()
        searchBar.becomeFirstResponder()
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) { reload() }
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) { dismissKeyboard() }
    override func dismissKeyboard() { searchBar.resignFirstResponder() }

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
