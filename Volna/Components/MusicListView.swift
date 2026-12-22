import SnapKit
import UIKit

final class MusicListView: UIView {
    let table: UITableView = {
        let tableView = MusicTableView(frame: .zero, style: .insetGrouped)
        tableView.showsVerticalScrollIndicator = false
        tableView.separatorStyle = .none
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

// При движении пальца прокрутка отменяет нажатие на кнопку.
private final class MusicTableView: UITableView {
    override func touchesShouldCancel(in view: UIView) -> Bool {
        if view is UIButton || view is ReleaseCard { return true }
        return super.touchesShouldCancel(in: view)
    }
}
