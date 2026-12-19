import Foundation

struct HomeViewModel {
    let catalog: Catalog
    let recent: [Track]

    var replay: [Track] {
        if recent.isEmpty { return Array(catalog.chart.prefix(3)) }
        return Array(recent.prefix(4))
    }

    var history: [Track] { Array(recent.prefix(3)) }
    var bands: [Artist] { Array(catalog.bands.prefix(4)) }
    var recommendations: [Track] { catalog.recommendations(after: recent) }

    var recommendationTitle: String {
        guard let last = recent.first else { return String(localized: "Recommended") }
        return String(format: String(localized: "For you · %@"), last.genreName)
    }

    static let waveGenres = Genre.allCases

    static func waveQueue(_ tracks: [Track], selection: Int) -> [Track] {
        guard waveGenres.indices.contains(selection) else { return tracks }

        func distance(_ track: Track) -> Int {
            guard let genre = Genre.find(track.genre),
                  let index = waveGenres.firstIndex(of: genre) else { return waveGenres.count }
            return abs(index - selection)
        }

        return tracks.sorted { first, second in distance(first) < distance(second) }
    }
}
