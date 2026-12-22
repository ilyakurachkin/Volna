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

    static func releases(_ tracks: [Track], movingToEnd featured: Track?) -> [Track] {
        guard let featured else { return tracks }
        let artist = featured.artist.trimmingCharacters(in: .whitespacesAndNewlines)
        var others: [Track] = []
        var currentBand: [Track] = []
        for track in tracks {
            let name = track.artist.trimmingCharacters(in: .whitespacesAndNewlines)
            if track.id == featured.id || name.caseInsensitiveCompare(artist) == .orderedSame {
                currentBand.append(track)
            } else {
                others.append(track)
            }
        }
        return others + currentBand
    }

    // Для свайпа нужны три страницы: предыдущая группа, текущая и следующая.
    static func bandPages(current: Track, tracks: [Track]) -> [Track] {
        var seen = Set<String>()
        var bands: [Track] = []
        for track in tracks {
            let artist = track.artist.lowercased()
            if seen.contains(artist) { continue }
            seen.insert(artist)
            bands.append(track)
        }

        let name = current.artist.lowercased()
        guard bands.count > 1,
              let index = bands.firstIndex(where: { band in band.artist.lowercased() == name }) else {
            return [current, current, current]
        }
        let previous = index == 0 ? bands.count - 1 : index - 1
        let next = index == bands.count - 1 ? 0 : index + 1
        return [bands[previous], current, bands[next]]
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
