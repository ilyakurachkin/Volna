import Foundation

struct Track: Codable, Equatable, Identifiable {
    let id: String
    let title: String
    let artist: String
    let album: String
    let genre: String
    let duration: Int
    let releaseDate: String
    let popularity: Int
    let color: String
    let audio: String
    let artwork: String?
    let lowAudio: String?

    // Заполняется на устройстве только для импортированных записей.
    var localCover: URL? = nil

    var genreName: String { Genre.name(genre) }
}
