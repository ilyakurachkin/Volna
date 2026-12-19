import Foundation

struct Album {
    struct Key: Hashable {
        let artist: String
        let title: String
    }

    let key: Key
    let tracks: [Track]
    var title: String { key.title }
    var artist: String { key.artist }
    var cover: Track? { tracks.first }
}
