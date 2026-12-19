import Foundation

enum AudioQuality: String, Codable, CaseIterable {
    case standard = "Стандартное"
    case dataSaver = "Экономия трафика"
}

struct LibraryState: Codable {
    var favorites: [String] = []
    var playlists: [Playlist] = []
    var history: [String] = []
    var quality: AudioQuality = .standard
    var needsSync = false
    var cloudLoaded: Bool?

    /// При первом входе объединяем списки, чтобы не потерять локальные изменения.
    /// При последующих обновлениях ждём, пока сохранятся все правки с телефона.
    mutating func applyCloudData(favorites: [String], playlists: [Playlist], isSaving: Bool) -> Bool {
        if cloudLoaded != true {
            let localFavorites = Set(self.favorites)
            let localPlaylists = Set(self.playlists.map(\.id))
            self.favorites += favorites.filter { id in !localFavorites.contains(id) }
            self.playlists += playlists.filter { playlist in !localPlaylists.contains(playlist.id) }
            cloudLoaded = true
            return true
        }

        guard !needsSync, !isSaving else { return false }
        self.favorites = favorites
        self.playlists = playlists
        return true
    }

    mutating func record(_ id: String) {
        history.removeAll { savedID in savedID == id }
        history.insert(id, at: 0)
        history = Array(history.prefix(50))
    }

    mutating func toggleFavorite(_ id: String) {
        if favorites.contains(id) {
            favorites.removeAll { savedID in savedID == id }
        } else {
            favorites.insert(id, at: 0)
        }
    }
}


extension AudioQuality {
    var displayName: String {
        switch self {
        case .standard: return String(localized: "Standard")
        case .dataSaver: return String(localized: "Data saver")
        }
    }
}
