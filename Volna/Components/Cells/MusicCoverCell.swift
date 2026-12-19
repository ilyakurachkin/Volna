import SnapKit
import UIKit

final class MusicCoverCell: UITableViewCell {
    private let name: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }()

    private let subtitle: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        return label
    }()

    private let image: ArtworkView = {
        ArtworkView(cornerRadius: 5)
    }()

    private lazy var labels: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [name, subtitle])
        stack.axis = .vertical
        stack.spacing = 4
        return stack
    }()

    private lazy var row: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [image, labels])
        stack.alignment = .center
        stack.spacing = 12
        return stack
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = Palette.surface
        accessoryType = .disclosureIndicator
        setupLayout()
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        image.display(nil)
    }

    func configure(title: String, detail: String?, cover: Track?) {
        image.display(cover)
        name.text = title
        subtitle.text = detail
    }

    private func setupLayout() {
        contentView.addSubview(row)
        row.snp.makeConstraints { make in make.edges.equalToSuperview().inset(12) }
        image.snp.makeConstraints { make in make.size.equalTo(55) }
    }

    required init?(coder: NSCoder) { nil }
}
