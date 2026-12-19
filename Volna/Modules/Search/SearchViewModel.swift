import Foundation

struct SearchViewModel {
    let catalog: Catalog
    let query: String

    init(catalog: Catalog, text: String?) {
        self.catalog = catalog
        query = text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    var suggestions: [String] {
        catalog.suggestions(query).filter { value in value.caseInsensitiveCompare(query) != .orderedSame }
    }

    var tracks: [Track] { catalog.search(query) }
    var bands: [Artist] { catalog.matchingBands(query) }
    var albums: [Album] { catalog.matchingAlbums(query) }
}
