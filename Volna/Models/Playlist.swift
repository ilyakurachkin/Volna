import Foundation

struct Playlist: Codable, Equatable, Identifiable {
    let id: String
    let title: String
    let description: String
    var trackIDs: [String]
}

extension Playlist {
    var displayTitle: String {
        switch (id, title) {
        case ("studio-picks", "На пределе"): return String(localized: "At the Limit")
        case ("late-night", "После полуночи"): return String(localized: "After Midnight")
        default: return title
        }
    }

    var displayDescription: String {
        switch (id, description) {
        case ("studio-picks", "Хардкор, хеви и трэш"): return String(localized: "Hardcore, heavy metal and thrash")
        case ("late-night", "От дум-метала до брутального дэта"): return String(localized: "From doom metal to brutal death metal")
        default: return description
        }
    }
}
