import SnapKit
import UIKit

final class LibraryHeader: UIView {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = String(localized: "Library")
        label.font = .systemFont(ofSize: 32, weight: .black)
        label.adjustsFontSizeToFitWidth = true
        label.accessibilityTraits = .header
        return label
    }()

    let search = circle("magnifyingglass", title: String(localized: "Search"))
    let create = circle("plus", title: String(localized: "Create playlist"), highlighted: true)
    let favorites = shortcut(String(localized: "Favorites"))
    let downloads = shortcut(String(localized: "My downloads"))
    let collections = shortcut(String(localized: "Collections"))
    let playlists = heading(String(localized: "My playlists"))
    let history = heading(String(localized: "Recent listens"))

    private let scroll: UIScrollView = {
        let view = UIScrollView()
        view.showsHorizontalScrollIndicator = false
        view.isDirectionalLockEnabled = true
        return view
    }()

    private let cards: UIStackView = {
        let stack = UIStackView()
        stack.spacing = 12
        return stack
    }()

    private var displayed: [Playlist]?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupLayout()
    }

    required init?(coder: NSCoder) { nil }

    private func setupLayout() {
        let top = UIStackView(arrangedSubviews: [titleLabel, search, create])
        top.spacing = 8
        let shortcuts = UIStackView(arrangedSubviews: [favorites, downloads, collections])
        shortcuts.spacing = 7
        shortcuts.distribution = .fillEqually
        [top, shortcuts, playlists, scroll, history].forEach { view in addSubview(view) }
        top.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(6)
            make.left.right.equalToSuperview().inset(18)
            make.height.equalTo(44)
        }
        shortcuts.snp.makeConstraints { make in
            make.top.equalTo(top.snp.bottom).offset(11)
            make.left.equalTo(top)
            make.right.equalTo(top)
            make.height.equalTo(44)
        }
        playlists.snp.makeConstraints { make in
            make.top.equalTo(shortcuts.snp.bottom).offset(12)
            make.left.equalTo(top)
            make.height.equalTo(44)
        }
        scroll.snp.makeConstraints { make in
            make.top.equalTo(playlists.snp.bottom).offset(12)
            make.left.right.equalToSuperview()
            make.height.equalTo(200)
        }
        scroll.addSubview(cards)
        cards.snp.makeConstraints { make in
            make.edges.equalTo(scroll.contentLayoutGuide).inset(UIEdgeInsets(top: 0, left: 18, bottom: 0, right: 18))
            make.height.equalTo(scroll.frameLayoutGuide)
        }
        history.snp.makeConstraints { make in
            make.left.equalTo(top)
            make.top.equalTo(scroll.snp.bottom).offset(16)
            make.height.equalTo(44)
        }
    }

    func display(_ items: [Playlist], open: @escaping (Playlist) -> Void) {
        guard displayed != items else { return }
        displayed = items
        cards.arrangedSubviews.forEach { card in card.removeFromSuperview() }
        if items.isEmpty {
            let card = PlaylistPoster(title: String(localized: "Create playlist"), subtitle: "+", genre: .thrash)
            card.addAction(UIAction { [weak self] _ in self?.create.sendActions(for: .touchUpInside) }, for: .touchUpInside)
            cards.addArrangedSubview(card)
            card.snp.makeConstraints { make in make.width.equalTo(scroll.frameLayoutGuide).offset(-36) }
            return
        }
        for (index, item) in items.enumerated() {
            let count = String(format: String(localized: "Tracks: %d"), item.trackIDs.count)
            let card = PlaylistPoster(title: item.title, subtitle: count, genre: PlaylistPoster.theme(at: index))
            card.addAction(UIAction { _ in open(item) }, for: .touchUpInside)
            cards.addArrangedSubview(card)
            card.snp.makeConstraints { make in make.width.equalTo(162) }
        }
    }

    private static func circle(_ symbol: String, title: String, highlighted: Bool = false) -> UIButton {
        let button = UIButton(type: .system)
        button.accessibilityLabel = title
        button.setImage(UIImage(systemName: symbol, withConfiguration: UIImage.SymbolConfiguration(weight: .bold)), for: .normal)
        button.tintColor = highlighted ? .black : .white
        button.backgroundColor = highlighted ? Palette.accent : UIColor(white: 0.13, alpha: 1)
        button.layer.cornerRadius = 22
        button.snp.makeConstraints { make in make.width.equalTo(44) }
        return button
    }

    private static func shortcut(_ title: String) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.baseBackgroundColor = UIColor(white: 0.13, alpha: 1)
        config.baseForegroundColor = .white
        config.cornerStyle = .capsule
        config.background.backgroundInsets = NSDirectionalEdgeInsets(top: 5, leading: 0, bottom: 5, trailing: 0)
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 6, bottom: 0, trailing: 6)
        var text = AttributedString(title)
        text.font = UIFont.boldSystemFont(ofSize: 13)
        config.attributedTitle = text
        let button = UIButton(configuration: config)
        button.titleLabel?.numberOfLines = 1
        button.titleLabel?.minimumScaleFactor = 0.8
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        return button
    }

    private static func heading(_ title: String) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title + "  ", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 23, weight: .black)
        button.setTitleColor(.white, for: .normal)
        button.setImage(UIImage(systemName: "chevron.right"), for: .normal)
        button.semanticContentAttribute = .forceRightToLeft
        button.tintColor = .secondaryLabel
        button.accessibilityLabel = title
        return button
    }
}
