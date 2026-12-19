import UIKit

struct MusicSection {
    let title: String?
    let rows: [MusicRow]

    var queue: [Track] {
        var tracks: [Track] = []
        for row in rows {
            if case .track(let track) = row {
                tracks.append(track)
            }
        }
        return tracks
    }
}

enum MusicRow {
    case track(Track)
    case custom(cell: @MainActor (UITableView, IndexPath) -> UITableViewCell, onSelect: (() -> Void)?)
}

// Для нового типа строки достаточно добавить фабричный метод и зарегистрировать ячейку.
extension MusicRow {
    static func action(_ title: String, _ detail: String?, _ icon: String, _ action: @escaping () -> Void) -> Self {
        .custom(cell: { table, index in
            let cell = table.dequeue(MusicTextCell.self, for: index)
            cell.configure(title: title, detail: detail, icon: icon, isAction: true)
            return cell
        }, onSelect: action)
    }

    static func notice(_ text: String) -> Self {
        .custom(cell: { table, index in
            let cell = table.dequeue(MusicTextCell.self, for: index)
            cell.configure(title: text)
            return cell
        }, onSelect: nil)
    }

    static func cover(_ title: String, _ detail: String?, _ cover: Track?, _ action: @escaping () -> Void) -> Self {
        .custom(cell: { table, index in
            let cell = table.dequeue(MusicCoverCell.self, for: index)
            cell.configure(title: title, detail: detail, cover: cover)
            return cell
        }, onSelect: action)
    }

    static func genres(_ names: [String], _ action: @escaping (String) -> Void) -> Self {
        .custom(cell: { table, index in
            let cell = table.dequeue(MusicGenreCell.self, for: index)
            cell.configure(genres: names, action: action)
            return cell
        }, onSelect: nil)
    }

    static func choice(_ track: Track, checked: Bool, onSelect: @escaping () -> Void) -> Self {
        .custom(cell: { table, index in
            let cell = table.dequeue(TrackCell.self, for: index)
            cell.configureForSelection(track, checked: checked)
            return cell
        }, onSelect: onSelect)
    }
}
