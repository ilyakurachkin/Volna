import Foundation

@MainActor
enum DetailSections {
    static func genre(_ genre: String, catalog: Catalog) -> [MusicSection] {
        let tracks = catalog.tracks.filter { track in track.genreName == genre }
        var rows = tracks.map(MusicRow.track)
        if rows.isEmpty {
            rows.append(.notice(String(localized: "No tracks in this genre yet")))
        }
        return [MusicSection(title: nil, rows: rows)]
    }

    static func artist(_ artist: Artist, catalog: Catalog, openAlbum: @escaping (Album) -> Void) -> [MusicSection] {
        let albums = catalog.albums(by: artist)
        let tracks = catalog.tracks(by: artist)
        var releases: [MusicRow] = []
        for album in albums {
            var year: String?
            if let cover = album.cover {
                year = String(cover.releaseDate.prefix(4))
            }
            releases.append(.cover(album.title, year, album.cover) {
                openAlbum(album)
            })
        }
        var about: [MusicRow] = []
        if let description = artist.description {
            about.append(.notice(description))
        }
        return [
            MusicSection(title: String(localized: "Genres"), rows: [.notice(catalog.genres(by: artist).joined(separator: " · "))]),
            MusicSection(title: String(localized: "About the band"), rows: about),
            MusicSection(title: String(localized: "Albums"), rows: releases),
            MusicSection(title: String(localized: "Tracks"), rows: tracks.map(MusicRow.track))
        ]
    }

    static func album(_ album: Album, catalog: Catalog, openArtist: @escaping (Artist) -> Void) -> [MusicSection] {
        var bands: [MusicRow] = []
        if let artist = catalog.bands.first(where: { band in band.name == album.artist }) {
            bands.append(.cover(artist.name, Genre.name(artist.genre), album.cover) {
                openArtist(artist)
            })
        }
        return [
            MusicSection(title: String(localized: "Band"), rows: bands),
            MusicSection(title: String(localized: "Tracks"), rows: album.tracks.map(MusicRow.track))
        ]
    }

    static func playlist(_ playlist: Playlist, editable: Bool, catalog: Catalog,
                         playlists: [Playlist], addTracks: @escaping (Playlist) -> Void) -> [MusicSection] {
        var current: Playlist? = playlist
        if editable {
            current = playlists.first { item in item.id == playlist.id }
        }
        let tracks = catalog.tracks(for: current?.trackIDs ?? [])
        var rows = tracks.map(MusicRow.track)
        if editable, let current {
            let add = MusicRow.action(String(localized: "Add tracks"), nil, "plus.circle.fill") {
                addTracks(current)
            }
            rows.insert(add, at: 0)
        } else if rows.isEmpty {
            rows = [.notice(String(localized: "No tracks in the catalog yet"))]
        }
        return [MusicSection(title: nil, rows: rows)]
    }
}
