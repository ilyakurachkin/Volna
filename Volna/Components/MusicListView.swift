import SnapKit
import UIKit

final class MusicListView: UIView {
    let table: UITableView = {
        let tableView = UITableView(frame: .zero, style: .insetGrouped)
        tableView.backgroundColor = Palette.background
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 62
        tableView.keyboardDismissMode = .onDrag
        tableView.register(TrackCell.self)
        tableView.register(MusicCoverCell.self)
        tableView.register(MusicGenreCell.self)
        tableView.register(MusicTextCell.self)
        return tableView
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = Palette.background
        addSubview(table)
        table.snp.makeConstraints { make in make.edges.equalToSuperview() }
    }

    required init?(coder: NSCoder) { nil }
}
