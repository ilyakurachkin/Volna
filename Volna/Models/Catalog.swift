import Foundation

struct Catalog: Codable {
    var tracks: [Track]
    var playlists: [Playlist]
    var artists: [Artist]

    static let empty = Catalog(tracks: [], playlists: [], artists: [])

    func tracks(for ids: [String]) -> [Track] {
        // Плейлист задаёт порядок и может содержать один трек несколько раз.
        var byID: [String: Track] = [:]
        for track in tracks where byID[track.id] == nil {
            byID[track.id] = track
        }

        var result: [Track] = []
        for id in ids {
            if let track = byID[id] { result.append(track) }
        }
        return result
    }

    // MARK: - Сортировка и жанры

    var releases: [Track] {
        tracks.sorted { first, second in first.releaseDate > second.releaseDate }
    }

    var chart: [Track] {
        tracks.sorted { first, second in first.popularity > second.popularity }
    }

    var genres: [String] {
        let ordered = Genre.allCases.map(\.title)
        let available = Set(tracks.map(\.genreName))
        return ordered + available.subtracting(ordered).sorted()
    }

    // MARK: - Альбомы и исполнители

    var albums: [Album] {
        var keys: [Album.Key] = []
        var groups: [Album.Key: [Track]] = [:]

        // Порядок альбомов определяется самым свежим треком каждого альбома.
        for track in releases {
            let key = Album.Key(artist: track.artist, title: track.album)
            if groups[key] == nil { keys.append(key) }
            groups[key, default: []].append(track)
        }

        var result: [Album] = []
        for key in keys {
            result.append(Album(key: key, tracks: groups[key] ?? []))
        }
        return result
    }

    var bands: [Artist] {
        var byName: [String: Artist] = [:]
        for artist in artists where byName[artist.name] == nil {
            byName[artist.name] = artist
        }

        var result: [Artist] = []
        var added = Set<String>()
        for track in releases {
            let name = track.artist
            guard added.insert(name).inserted else { continue }
            if let artist = byName[name] {
                result.append(artist)
            } else {
                result.append(Artist(id: name, name: name, genre: track.genreName, description: nil))
            }
        }

        for artist in artists where added.insert(artist.name).inserted {
            result.append(artist)
        }
        return result
    }

    func tracks(by artist: Artist) -> [Track] {
        releases.filter { track in track.artist == artist.name }
    }

    func albums(by artist: Artist) -> [Album] {
        albums.filter { album in album.artist == artist.name }
    }

    func genres(by artist: Artist) -> [String] {
        var linked: Set<String> = [Genre.name(artist.genre)]
        for track in tracks(by: artist) { linked.insert(track.genreName) }
        let ordered = genres
        return ordered.filter(linked.contains) + linked.subtracting(ordered).sorted()
    }

    // MARK: - Поиск

    func matchingBands(_ query: String) -> [Artist] {
        bands.filter { artist in matches(query, in: [artist.name] + genres(by: artist)) }
    }

    func matchingAlbums(_ query: String) -> [Album] {
        albums.filter { album in matches(query, in: [album.title, album.artist]) }
    }

    func search(_ query: String) -> [Track] {
        tracks.filter { track in
            let fields = [track.title, track.artist, track.album, track.genre, track.genreName]
            return matches(query, in: fields)
        }
    }

    private func matches(_ query: String, in fields: [String]) -> Bool {
        let text = fields.joined(separator: " ")
        for word in query.split(whereSeparator: \.isWhitespace) {
            if text.range(of: word, options: [.caseInsensitive, .diacriticInsensitive]) == nil {
                return false
            }
        }
        return true
    }

    func suggestions(_ query: String) -> [String] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        var values = Set<String>()
        for track in tracks {
            values.insert(track.title)
            values.insert(track.artist)
            values.insert(track.album)
            values.insert(track.genreName)
        }
        for artist in artists { values.insert(artist.name) }
        let matches = values.filter { value in value.localizedCaseInsensitiveContains(query) }
        return Array(matches.sorted().prefix(5))
    }

    // MARK: - Рекомендации

    func recommendations(after recent: [Track]) -> [Track] {
        guard let genre = recent.first?.genreName else { return Array(chart.prefix(4)) }
        let heard = Set(recent.map(\.id))
        var sameGenre: [Track] = []
        var otherGenres: [Track] = []
        for track in chart where !heard.contains(track.id) {
            if track.genreName == genre {
                sameGenre.append(track)
            } else {
                otherGenres.append(track)
            }
        }
        return Array((sameGenre + otherGenres).prefix(4))
    }
}
