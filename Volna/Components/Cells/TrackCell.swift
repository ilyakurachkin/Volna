import SnapKit
import UIKit

final class TrackCell: UITableViewCell {
    private let artwork: ArtworkView = {
        let view = ArtworkView()
        view.setContentCompressionResistancePriority(.required, for: .horizontal)
        return view
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 2
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 2
        return label
    }()

    private let menuButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "ellipsis"), for: .normal)
        button.accessibilityLabel = String(localized: "Track options")
        button.showsMenuAsPrimaryAction = true
        return button
    }()

    private lazy var text: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        stack.axis = .vertical
        stack.spacing = 3
        return stack
    }()

    private lazy var row: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [artwork, text, menuButton])
        stack.alignment = .center
        stack.spacing = 11
        return stack
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = Palette.surface
        setupLayout()
    }

    private func setupLayout() {
        contentView.addSubview(row)
        row.snp.makeConstraints { make in make.edges.equalToSuperview().inset(UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 6)) }
        artwork.snp.makeConstraints { make in make.width.height.equalTo(46) }
        menuButton.snp.makeConstraints { make in make.width.height.equalTo(44) }
    }

    required init?(coder: NSCoder) { nil }

    override func prepareForReuse() {
        super.prepareForReuse()
        artwork.display(nil)
        menuButton.menu = nil
    }

    func configureForSelection(_ track: Track, checked: Bool) {
        titleLabel.text = track.title
        subtitleLabel.text = track.artist
        artwork.display(track)
        menuButton.menu = nil
        menuButton.isUserInteractionEnabled = false
        menuButton.isAccessibilityElement = false
        if checked {
            menuButton.setImage(UIImage(systemName: "checkmark.circle.fill"), for: .normal)
            menuButton.tintColor = Palette.accent
            accessibilityTraits = [.button, .selected]
        } else {
            menuButton.setImage(UIImage(systemName: "circle"), for: .normal)
            menuButton.tintColor = .secondaryLabel
            accessibilityTraits = .button
        }
    }

    func configure(_ track: Track, downloaded: Bool, liked: Bool, menu: UIMenu) {
        menuButton.isUserInteractionEnabled = true
        menuButton.isAccessibilityElement = true
        menuButton.setImage(UIImage(systemName: "ellipsis"), for: .normal)
        menuButton.tintColor = nil
        accessibilityTraits = .none
        titleLabel.text = track.title
        var details = [track.artist]
        if track.audio.isEmpty && !downloaded {
            details.append(String(localized: "Add MP3"))
        }
        if downloaded {
            details.append(String(localized: "Offline"))
        }
        if liked {
            details.append(String(localized: "In favorites"))
        }
        subtitleLabel.text = details.joined(separator: " · ")
        artwork.display(track)
        menuButton.menu = menu
        menuButton.accessibilityLabel = String(format: String(localized: "Options for %@"), track.title)
    }
}
