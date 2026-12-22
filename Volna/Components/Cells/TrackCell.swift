import SnapKit
import UIKit

final class TrackCell: UITableViewCell {
    private let artwork: ArtworkView = {
        let view = ArtworkView(cornerRadius: 5)
        view.setContentCompressionResistancePriority(.required, for: .horizontal)
        return view
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 1
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 1
        return label
    }()

    private let downloadButton: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = Palette.accent
        button.setPreferredSymbolConfiguration(.init(pointSize: 16, weight: .semibold), forImageIn: .normal)
        return button
    }()

    private var onDownload: (() -> Void)?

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
        stack.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        stack.spacing = 3
        return stack
    }()

    private lazy var row: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [artwork, text, downloadButton, menuButton])
        stack.alignment = .center
        stack.spacing = 12
        stack.setCustomSpacing(2, after: text)
        stack.setCustomSpacing(0, after: downloadButton)
        return stack
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundConfiguration = .clear()
        downloadButton.addAction(UIAction { [weak self] _ in self?.onDownload?() }, for: .touchUpInside)
        setupLayout()
    }

    private func setupLayout() {
        contentView.addSubview(row)
        row.snp.makeConstraints { make in make.edges.equalToSuperview().inset(UIEdgeInsets(top: 11, left: 2, bottom: 11, right: 0)) }
        artwork.snp.makeConstraints { make in make.width.height.equalTo(52) }
        downloadButton.snp.makeConstraints { make in make.size.equalTo(44).priority(999) }
        menuButton.snp.makeConstraints { make in make.width.height.equalTo(44) }
    }

    required init?(coder: NSCoder) { nil }

    override func prepareForReuse() {
        super.prepareForReuse()
        onDownload = nil
        artwork.display(nil)
        menuButton.menu = nil
    }

    func configureForSelection(_ track: Track, checked: Bool) {
        onDownload = nil
        downloadButton.isHidden = true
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

    func configure(_ track: Track, downloaded: Bool, downloading: Bool, menu: UIMenu,
                   onDownload: @escaping () -> Void) {
        self.onDownload = onDownload
        downloadButton.isHidden = false
        downloadButton.alpha = track.audio.isEmpty && !downloaded ? 0 : 1
        downloadButton.isEnabled = !downloaded && !downloading
        var icon = "arrow.down.to.line"
        var action = String(localized: "Download")
        if downloading {
            icon = "ellipsis.circle"
            action = String(localized: "Downloading…")
        } else if downloaded {
            icon = "checkmark.circle.fill"
            action = String(localized: "Offline")
        }
        downloadButton.setImage(UIImage(systemName: icon), for: .normal)
        downloadButton.accessibilityLabel = action + ", " + track.title
        menuButton.isUserInteractionEnabled = true
        menuButton.isAccessibilityElement = true
        menuButton.setImage(UIImage(systemName: "ellipsis"), for: .normal)
        menuButton.tintColor = .secondaryLabel
        accessibilityTraits = .none
        titleLabel.text = track.title
        subtitleLabel.text = track.artist
        if track.audio.isEmpty && !downloaded {
            subtitleLabel.text = track.artist + " · " + String(localized: "Add MP3")
        }
        artwork.display(track)
        menuButton.menu = menu
        menuButton.accessibilityLabel = String(format: String(localized: "Options for %@"), track.title)
    }
}
