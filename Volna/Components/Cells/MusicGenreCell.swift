import UIKit
import SnapKit

final class MusicGenreCell: UITableViewCell {
    private let heading: UILabel = {
        let label = UILabel()
        label.text = String(localized: "Genres")
        label.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: .systemFont(ofSize: 27, weight: .black))
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.setContentCompressionResistancePriority(.required, for: .vertical)
        label.accessibilityTraits = .header
        return label
    }()

    private let counter: UILabel = {
        let label = UILabel()
        label.font = .monospacedDigitSystemFont(ofSize: 14, weight: .bold)
        label.textColor = .secondaryLabel
        return label
    }()

    private let carousel: GenreCarousel = { GenreCarousel() }()
    private let pages: UIPageControl = {
        let control = UIPageControl()
        control.hidesForSinglePage = true
        return control
    }()

    private let sectionTitle: UILabel = {
        let label = UILabel()
        label.text = String(localized: "In this style")
        label.font = .systemFont(ofSize: 21, weight: .bold)
        label.adjustsFontSizeToFitWidth = true
        return label
    }()

    private let previous: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = .white
        button.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        button.accessibilityLabel = String(localized: "Previous genre")
        return button
    }()

    private let nextGenre: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = .white
        button.setImage(UIImage(systemName: "chevron.right"), for: .normal)
        button.accessibilityLabel = String(localized: "Next genre")
        return button
    }()

    private let cover: ArtworkView = { ArtworkView(cornerRadius: 12) }()
    private let trackTitle: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.numberOfLines = 2
        return label
    }()
    private let artist: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .secondaryLabel
        return label
    }()
    private let trackButton: UIButton = { UIButton(type: .custom) }()
    private var genres: [String] = []
    private var index = 0
    private var onOpen: ((String) -> Void)?
    var onSelection: ((String) -> Void)?
    var onPlay: (() -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        backgroundConfiguration = .clear()
        setupLayout()
        setupActions()
    }

    required init?(coder: NSCoder) { nil }

    private func setupLayout() {
        let header = UIStackView(arrangedSubviews: [heading, UIView(), counter])
        header.alignment = .center
        let navigation = UIStackView(arrangedSubviews: [sectionTitle, UIView(), previous, nextGenre])
        let labels = UIStackView(arrangedSubviews: [trackTitle, artist])
        labels.axis = .vertical
        labels.spacing = 4
        let track = UIStackView(arrangedSubviews: [cover, labels])
        track.alignment = .center
        track.spacing = 14
        track.isUserInteractionEnabled = false
        trackButton.snp.makeConstraints { make in make.height.greaterThanOrEqualTo(68) }
        trackButton.addSubview(track)
        track.snp.makeConstraints { make in make.edges.equalToSuperview().inset(UIEdgeInsets(top: 6, left: 0, bottom: 6, right: 0)) }
        cover.snp.makeConstraints { make in make.size.equalTo(56).priority(999) }
        for button in [previous, nextGenre] {
            button.snp.makeConstraints { make in make.size.equalTo(44) }
        }
        let stack = UIStackView(arrangedSubviews: [header, carousel, pages, navigation, trackButton])
        stack.axis = .vertical
        contentView.addSubview(stack)
        stack.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(5)
            make.top.bottom.equalToSuperview().inset(16)
        }
        carousel.snp.makeConstraints { make in
            make.height.equalTo(carousel.snp.width).multipliedBy(0.91).priority(999)
            make.height.lessThanOrEqualTo(370)
        }
        pages.snp.makeConstraints { make in make.height.equalTo(44) }
    }

    private func setupActions() {
        previous.addAction(UIAction { [weak self] _ in self?.carousel.move(-1) }, for: .touchUpInside)
        nextGenre.addAction(UIAction { [weak self] _ in self?.carousel.move(1) }, for: .touchUpInside)
        pages.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.select(self.pages.currentPage, animated: true)
        }, for: .valueChanged)
        carousel.onSelect = { [weak self] index in self?.select(index, animated: true) }
        carousel.onOpen = { [weak self] in
            guard let self, self.genres.indices.contains(self.index) else { return }
            self.onOpen?(self.genres[self.index])
        }
        trackButton.addAction(UIAction { [weak self] _ in self?.onPlay?() }, for: .touchUpInside)
    }

    func configure(genres: [String], action: @escaping (String) -> Void) {
        onOpen = action
        guard genres != self.genres else { return }
        self.genres = genres
        pages.numberOfPages = genres.count
        carousel.configure(genres)
    }

    func restore(_ name: String) {
        select(genres.firstIndex(of: name) ?? 0, animated: false)
    }

    private func select(_ newIndex: Int, animated: Bool) {
        guard genres.indices.contains(newIndex) else { return }
        if animated && index == newIndex {
            carousel.select(index, animated: true)
            return
        }
        index = newIndex
        let accent = carousel.select(index, animated: animated)
        pages.currentPage = index
        pages.currentPageIndicatorTintColor = accent
        counter.text = String(format: "%02d / %02d", index + 1, genres.count)
        carousel.accessibilityValue = genres[index]
        if animated { UISelectionFeedbackGenerator().selectionChanged() }
        onSelection?(genres[index])
    }

    func display(_ track: Track?) {
        trackTitle.text = track?.title ?? String(localized: "No tracks in this genre yet")
        artist.text = track?.artist
        cover.isHidden = track == nil
        cover.display(track)
        trackButton.isEnabled = track != nil
        if let track {
            trackButton.accessibilityLabel = String(localized: "Play ") + track.title + ", " + track.artist
        } else {
            trackButton.accessibilityLabel = trackTitle.text
        }
    }
}
