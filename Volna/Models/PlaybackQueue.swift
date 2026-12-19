import Foundation

enum RepeatMode: String, CaseIterable {
    case off, all, one

    var next: RepeatMode {
        switch self {
        case .off: return .all
        case .all: return .one
        case .one: return .off
        }
    }
}

struct PlaybackQueue {
    private(set) var order: [Track] = []
    private(set) var index = 0

    var current: Track? {
        guard order.indices.contains(index) else { return nil }
        return order[index]
    }

    mutating func configure(_ tracks: [Track], current: Track, shuffled: Bool) {
        if shuffled {
            let remaining = tracks.filter { track in track.id != current.id }
            order = [current] + remaining.shuffled()
            index = 0
            return
        }

        order = tracks
        if let position = tracks.firstIndex(where: { track in track.id == current.id }) {
            index = position
        } else {
            order.insert(current, at: 0)
            index = 0
        }
    }

    mutating func move(_ step: Int, repeatMode: RepeatMode, automatic: Bool = false) -> Track? {
        guard !order.isEmpty else { return nil }
        if automatic && repeatMode == .one { return current }
        let destination = index + step
        if order.indices.contains(destination) {
            index = destination
        } else if repeatMode == .all {
            index = step < 0 ? order.count - 1 : 0
        } else {
            return nil
        }
        return current
    }
}
