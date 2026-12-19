import SnapKit
import UIKit

final class MusicGenreCell: UITableViewCell {
    private let heading: UILabel = {
        let label = UILabel()
        label.text = String(localized: "Genres")
        label.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: .systemFont(ofSize: 27, weight: .black))
        label.adjustsFontForContentSizeCategory = true
        label.accessibilityTraits.insert(.header)
        return label
    }()

    private lazy var grid: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [heading])
        stack.axis = .vertical
        stack.spacing = 10
        stack.setCustomSpacing(14, after: heading)
        return stack
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundConfiguration = .clear()
        setupLayout()
    }

    required init?(coder: NSCoder) { nil }

    private func setupLayout() {
        contentView.addSubview(grid)
        grid.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            make.top.bottom.equalToSuperview().inset(5)
        }
    }

    func configure(genres: [String], action: @escaping (String) -> Void) {
        for view in grid.arrangedSubviews.dropFirst() {
            view.removeFromSuperview()
        }
        for start in stride(from: 0, to: genres.count, by: 2) {
            let row = makeRow()
            for genre in genres[start..<min(start + 2, genres.count)] {
                let poster = GenrePoster(genre: genre)
                poster.addAction(UIAction { _ in action(genre) }, for: .touchUpInside)
                row.addArrangedSubview(poster)
            }
            if row.arrangedSubviews.count == 1 { row.addArrangedSubview(UIView()) }
            grid.addArrangedSubview(row)
        }
    }

    private func makeRow() -> UIStackView {
        let row = UIStackView()
        row.distribution = .fillEqually
        row.spacing = 10
        return row
    }
}
