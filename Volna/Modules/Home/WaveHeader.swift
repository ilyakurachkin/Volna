import SnapKit
import UIKit
import Lottie

final class WaveHeader: UIView {
    private var stageBottom: Constraint?
    private var rowHeight: Constraint?
    private var artworkSize: Constraint?
    private var cards: [ReleaseCard] = []
    private var step: CGFloat { max(1, (scroll.bounds.width - 20) / 3) }
    private lazy var releaseTap: UITapGestureRecognizer = {
        let tap = UITapGestureRecognizer(target: self, action: #selector(selectRelease))
        tap.delegate = self
        return tap
    }()

    private let stage: BandStageView = { BandStageView() }()
    private let heading: UILabel = {
        let label = UILabel()
        label.text = String(localized: "MY\nWAVE").replacingOccurrences(of: "\n", with: " ")
        label.textColor = Palette.accent
        label.font = .systemFont(ofSize: 15, weight: .black)
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        return label
    }()

    private let artwork: ArtworkView = {
        let view = ArtworkView(cornerRadius: 12)
        view.layer.borderWidth = 1
        view.layer.borderColor = UIColor.white.withAlphaComponent(0.35).cgColor
        return view
    }()

    private let song: UIButton = {
        var style: UIButton.Configuration
        if #available(iOS 26.0, *) {
            style = .glass()
        } else {
            style = .plain()
            style.background.visualEffect = UIBlurEffect(style: .systemThinMaterialDark)
            style.background.backgroundColor = UIColor.white.withAlphaComponent(0.08)
            style.background.strokeColor = UIColor.white.withAlphaComponent(0.22)
            style.background.strokeWidth = 0.75
        }
        style.cornerStyle = .capsule
        return UIButton(configuration: style)
    }()

    private let songProgress: SongProgressView = { SongProgressView() }()

    private let play: UIButton = {
        let button = UIButton(type: .system)
        button.backgroundColor = Palette.accent
        button.tintColor = .black
        button.layer.cornerRadius = 27
        button.setPreferredSymbolConfiguration(.init(pointSize: 24, weight: .bold), forImageIn: .normal)
        return button
    }()

    private let favorite: UIButton = {
        let button = UIButton(type: .system)
        button.setPreferredSymbolConfiguration(.init(pointSize: 22, weight: .medium), forImageIn: .normal)
        return button
    }()

    private let shuffle: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "shuffle", withConfiguration: UIImage.SymbolConfiguration(pointSize: 21, weight: .semibold)), for: .normal)
        button.tintColor = .white
        button.accessibilityLabel = String(localized: "Shuffle")
        return button
    }()

    private let logo: UIImageView = {
        let imageView = UIImageView(image: UIImage(named: "Wordmark"))
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let search: UIButton = {
        let button = UIButton(type: .system)
        button.accessibilityLabel = String(localized: "Search library")
        button.setImage(UIImage(systemName: "magnifyingglass"), for: .normal)
        button.tintColor = .white
        button.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        button.layer.cornerRadius = 22
        return button
    }()

    private let releases: UILabel = {
        let label = UILabel()
        label.text = String(localized: "New releases")
        label.font = .systemFont(ofSize: 25, weight: .heavy)
        label.textColor = .white
        label.accessibilityTraits = .header
        return label
    }()

    private let scroll: UIScrollView = {
        let scrollView = HorizontalStrip()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.showsHorizontalScrollIndicator = false
        return scrollView
    }()

    private let emptyLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.textAlignment = .center
        label.text = String(localized: "Your first tracks will appear here")
        return label
    }()

    private var visibleReleases: [Track] = []
    private var current: Track?
    private var topConstraint: Constraint?
    func fit(width: CGFloat, availableHeight: CGFloat, top: CGFloat) {
        let row = ceil((min(width, 422) - 20) / 3) + 15
        let gap = min(52, max(10, (availableHeight - 560) * 0.3))
        topConstraint?.update(offset: top + 4)
        rowHeight?.update(offset: row)
        stageBottom?.update(inset: row + 70 + gap)
        artworkSize?.update(offset: availableHeight < 630 ? 54 : 74)
    }

    var onBrowse: ((Track) -> Void)?
    var onToggle: (() -> Void)?
    var onOpen: (() -> Void)?
    var onFavorite: (() -> Void)?
    var onShuffle: (() -> Void)?
    var onPlay: ((Track) -> Void)?
    var onSearch: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = Palette.background
        setupLayout()
        setupReleases()
        setupActions()
    }

    required init?(coder: NSCoder) { nil }

    private func setupActions() {
        stage.onBrowse = { [weak self] track in self?.onBrowse?(track) }
        search.addAction(UIAction { [weak self] _ in self?.onSearch?() }, for: .touchUpInside)
        play.addAction(UIAction { [weak self] _ in self?.onToggle?() }, for: .touchUpInside)
        favorite.addAction(UIAction { [weak self] _ in self?.onFavorite?() }, for: .touchUpInside)
        shuffle.addAction(UIAction { [weak self] _ in self?.onShuffle?() }, for: .touchUpInside)
        song.addAction(UIAction { [weak self] _ in self?.onOpen?() }, for: .touchUpInside)
        artwork.isUserInteractionEnabled = true
        artwork.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(openPlayer)))
    }

    @objc private func openPlayer() { onOpen?() }

    private func setupLayout() {
        for item in [stage, logo, search, heading, artwork, song, play, shuffle, favorite] {
            addSubview(item)
        }
        stage.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            stageBottom = make.bottom.equalToSuperview().inset(282).constraint
        }
        search.snp.makeConstraints { make in
            topConstraint = make.top.equalToSuperview().offset(4).constraint
            make.trailing.equalToSuperview().inset(16)
            make.size.equalTo(44)
        }
        logo.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(16)
            make.centerY.equalTo(search)
            make.size.equalTo(CGSize(width: 76, height: 40))
        }
        heading.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalTo(search)
            make.leading.greaterThanOrEqualTo(logo.snp.trailing).offset(6)
        }
        stage.pages.snp.makeConstraints { make in
            make.leading.trailing.equalTo(stage)
            make.top.equalTo(search.snp.bottom)
            make.bottom.equalTo(song.snp.top)
        }
        shuffle.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(10)
            make.centerY.equalTo(play)
            make.size.equalTo(44)
        }
        play.snp.makeConstraints { make in
            make.leading.equalTo(shuffle.snp.trailing).offset(6)
            make.bottom.equalTo(stage).inset(4)
            make.size.equalTo(54)
        }
        song.addSubview(songProgress)
        songProgress.snp.makeConstraints { make in make.edges.equalToSuperview() }
        song.snp.makeConstraints { make in
            make.leading.equalTo(play.snp.trailing).offset(8)
            make.trailing.equalTo(favorite.snp.leading).offset(-6)
            make.centerY.height.equalTo(play)
        }
        favorite.snp.makeConstraints { make in
            make.trailing.equalToSuperview().inset(10)
            make.centerY.equalTo(play)
            make.size.equalTo(44)
        }
        artwork.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.bottom.equalTo(song.snp.top).offset(-16)
            artworkSize = make.size.equalTo(74).constraint
        }
    }

    private func setupReleases() {
        for item in [releases, scroll, emptyLabel] { addSubview(item) }
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.alwaysBounceVertical = false
        scroll.decelerationRate = .fast
        scroll.delegate = self
        scroll.addGestureRecognizer(releaseTap)
        releaseTap.require(toFail: scroll.panGestureRecognizer)
        emptyLabel.snp.makeConstraints { make in
            make.centerY.equalTo(scroll)
            make.leading.trailing.equalToSuperview().inset(20)
        }
        releases.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(18)
            make.height.equalTo(44)
            make.bottom.equalTo(scroll.snp.top).offset(-10)
        }
        scroll.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.width.equalToSuperview().priority(999)
            make.width.lessThanOrEqualTo(422)
            make.bottom.equalToSuperview().inset(16)
            rowHeight = make.height.equalTo(146).constraint
        }
    }

    func show(_ track: Track?, tracks: [Track], playing: Bool, liked: Bool) {
        for item in [artwork, song, play, favorite, shuffle] { item.isHidden = track == nil }
        shuffle.isEnabled = tracks.count > 1
        play.setImage(UIImage(systemName: playing ? "pause.fill" : "play.fill"), for: .normal)
        play.accessibilityLabel = playing ? String(localized: "Pause") : String(localized: "Play My Wave")
        favorite.setImage(UIImage(systemName: liked ? "heart.fill" : "heart"), for: .normal)
        favorite.tintColor = liked ? Palette.accent : .white
        favorite.accessibilityLabel = liked ? String(localized: "Remove from favorites") : String(localized: "Add to favorites")
        stage.display(track, tracks: tracks)
        guard current != track else { return }
        current = track
        artwork.display(track)
        songProgress.titleLabel.text = track?.title
        song.accessibilityLabel = String(format: String(localized: "Open player, %@"), track?.title ?? "")
    }

    func displayProgress(_ elapsed: Double, duration: Double) {
        let value = duration > 0 ? elapsed / duration : 0
        songProgress.fraction = value.isFinite ? CGFloat(min(1, max(0, value))) : 0
    }

    func display(_ releases: [Track]) {
        emptyLabel.isHidden = !releases.isEmpty
        scroll.isHidden = releases.isEmpty
        guard visibleReleases != releases else { return }

        let oldCards = cards
        visibleReleases = releases
        cards = []
        for track in releases {
            if let existing = oldCards.first(where: { card in card.track == track }) {
                cards.append(existing)
                continue
            }
            let card = ReleaseCard(track: track)
            card.onPlay = { [weak self] in self?.onPlay?(track) }
            scroll.addSubview(card)
            cards.append(card)
        }
        for card in oldCards where !cards.contains(card) { card.removeFromSuperview() }
        scroll.setContentOffset(.zero, animated: false)
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard scroll.bounds.width > 0 else { return }
        let extra = CGFloat(max(0, cards.count - 3)) * step
        scroll.contentSize = CGSize(width: scroll.bounds.width + extra, height: scroll.bounds.height)
        layoutArc()
    }

    private func layoutArc() {
        let side = step - 10
        guard side > 0 else { return }
        let left = scroll.bounds.width / 2 - CGFloat(min(3, cards.count) - 1) * step / 2
        for (index, card) in cards.enumerated() {
            let x = left + CGFloat(index) * step
            let distance = min(1, max(-1, (x - scroll.bounds.midX) / step))
            let y = 4 + 19 * distance * distance
            card.frame = CGRect(x: x - side / 2, y: y, width: side, height: side)
            card.positionOnArc(distance)
        }
    }
}

extension WaveHeader: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard gestureRecognizer === releaseTap else { return true }
        var view: UIView? = scroll
        while let current = view {
            if let list = current as? UIScrollView, list.isDragging || list.isDecelerating { return false }
            view = current.superview
        }
        return true
    }

    @objc private func selectRelease(_ tap: UITapGestureRecognizer) {
        let point = tap.location(in: scroll)
        let card = cards.first { card in card.frame.contains(point) }
        card?.onPlay?()
    }
}

extension WaveHeader: UIScrollViewDelegate {
    func scrollViewWillEndDragging(_ scrollView: UIScrollView, withVelocity velocity: CGPoint,
                                   targetContentOffset target: UnsafeMutablePointer<CGPoint>) {
        let last = CGFloat(max(0, cards.count - 3))
        let index = (target.pointee.x / step).rounded()
        target.pointee.x = min(last, max(0, index)) * step
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        layoutArc()
    }
}

// Вертикальное движение сразу передаём таблице.
final class HorizontalStrip: UIScrollView {
    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if gestureRecognizer === panGestureRecognizer {
            let velocity = panGestureRecognizer.velocity(in: self)
            return abs(velocity.x) > abs(velocity.y)
        }
        return super.gestureRecognizerShouldBegin(gestureRecognizer)
    }

    override func touchesShouldCancel(in view: UIView) -> Bool {
        if view is UIButton || view is ReleaseCard { return true }
        return super.touchesShouldCancel(in: view)
    }
}
