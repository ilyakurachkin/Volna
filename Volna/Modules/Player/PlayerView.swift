import AVKit
import SnapKit
import UIKit

final class PlayerView: UIView, UIGestureRecognizerDelegate {
    private let artwork: CoverStrip = { CoverStrip() }()
    private var queue: [Track] = []

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.adjustsFontForContentSizeCategory = true
        label.font = .systemFont(ofSize: 30, weight: .black)
        label.accessibilityTraits.insert(.header)
        label.numberOfLines = 0
        return label
    }()

    private let artistLabel: UILabel = {
        let label = UILabel()
        label.adjustsFontForContentSizeCategory = true
        label.font = .systemFont(ofSize: 18, weight: .medium)
        label.numberOfLines = 0
        label.textColor = .secondaryLabel
        return label
    }()

    private let leftTime: UILabel = {
        let label = UILabel()
        label.adjustsFontForContentSizeCategory = true
        label.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
        label.textColor = .secondaryLabel
        return label
    }()

    private let rightTime: UILabel = {
        let label = UILabel()
        label.adjustsFontForContentSizeCategory = true
        label.font = .monospacedDigitSystemFont(ofSize: 13, weight: .regular)
        label.textColor = .secondaryLabel
        return label
    }()

    private let caption: UILabel = {
        let label = UILabel()
        label.text = String(localized: "N O W   P L A Y I N G")
        label.font = Palette.displayFont(.subheadline, size: 13)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        return label
    }()

    private let slider: WaveSlider = {
        let view = WaveSlider()
        view.accessibilityLabel = String(localized: "Playback position")
        return view
    }()

    private let glow: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.locations = [0, 0.62, 1]
        return layer
    }()

    private let queueButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle(String(localized: "  Queue"), for: .normal)
        button.setImage(UIImage(systemName: "list.bullet"), for: .normal)
        button.showsMenuAsPrimaryAction = true
        return button
    }()

    private let favorite: UIButton = {
        let button = symbolButton("heart", label: String(localized: "Add to favorites"))
        button.tintColor = Palette.accent
        return button
    }()

    private let shuffle: UIButton = {
        symbolButton("shuffle", label: String(localized: "Shuffle"))
    }()

    private let previous: UIButton = {
        symbolButton("backward.end.fill", label: String(localized: "Previous track"))
    }()

    private let play: UIButton = {
        let button = symbolButton("play.fill", label: String(localized: "Play"), size: 32)
        button.tintColor = .black
        button.backgroundColor = Palette.accent
        button.layer.cornerRadius = 33
        return button
    }()

    private let nextButton: UIButton = {
        symbolButton("forward.end.fill", label: String(localized: "Next track"))
    }()

    private let repeatButton: UIButton = {
        symbolButton("repeat", label: String(localized: "Repeat"))
    }()

    private let close: UIButton = {
        symbolButton("chevron.down", label: String(localized: "Minimize player"), size: 17)
    }()

    private let spacer: UIView = {
        UIView()
    }()

    private let scroll: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceVertical = false
        scrollView.delaysContentTouches = false
        return scrollView
    }()

    private let playSlot: UIView = {
        UIView()
    }()

    private let route: AVRoutePickerView = {
        let view = AVRoutePickerView()
        view.tintColor = .white
        view.activeTintColor = Palette.accent
        return view
    }()

    // MARK: - Расположение элементов

    private lazy var toolbar: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [close, caption, spacer])
        stack.alignment = .center
        return stack
    }()

    private lazy var labels: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [titleLabel, artistLabel])
        stack.axis = .vertical
        stack.spacing = 4
        return stack
    }()

    private lazy var metadata: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [labels, favorite])
        stack.alignment = .center
        stack.spacing = 12
        return stack
    }()

    private lazy var time: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [leftTime, rightTime])
        stack.distribution = .equalSpacing
        return stack
    }()

    private lazy var timeline: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [slider, time])
        stack.axis = .vertical
        stack.spacing = 3
        return stack
    }()

    private lazy var controls: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [shuffle, previous, playSlot, nextButton, repeatButton])
        stack.distribution = .fillEqually
        return stack
    }()

    private lazy var footer: UIStackView = {
        UIStackView(arrangedSubviews: [route, UIView(), queueButton])
    }()

    private lazy var body: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [artwork, metadata, timeline, controls, footer])
        stack.axis = .vertical
        stack.spacing = 19
        return stack
    }()

    // MARK: - События плеера

    var onPullDown: ((UIPanGestureRecognizer) -> Void)?
    var onClose: (() -> Void)?
    var onPlay: (() -> Void)?
    var onPrevious: (() -> Void)?
    var onSwipeToPrevious: (() -> Void)?
    var onNext: (() -> Void)?
    var onShuffle: (() -> Void)?
    var onRepeat: (() -> Void)?
    var onFavorite: (() -> Void)?
    var onSelectTrack: ((Track) -> Void)?
    var onSeek: ((Double) -> Void)?

    private var renderedTrackID: String?

    override init(frame: CGRect) {
        super.init(frame: frame)
        overrideUserInterfaceStyle = .dark
        backgroundColor = .black
        layer.addSublayer(glow)
        tintColor = .white
        setupLayout()
        setupActions()
    }

    private func setupActions() {
        let pullDown = UIPanGestureRecognizer(target: self, action: #selector(pullPlayer))
        pullDown.delegate = self
        pullDown.maximumNumberOfTouches = 1
        addGestureRecognizer(pullDown)
        scroll.panGestureRecognizer.require(toFail: pullDown)

        let pan = UIPanGestureRecognizer(target: self, action: #selector(dragCover))
        pan.delegate = self
        pan.maximumNumberOfTouches = 1
        scroll.addGestureRecognizer(pan)

        close.addAction(UIAction { [weak self] _ in self?.onClose?() }, for: .touchUpInside)
        play.addAction(UIAction { [weak self] _ in self?.onPlay?() }, for: .touchUpInside)
        previous.addAction(UIAction { [weak self] _ in self?.onPrevious?() }, for: .touchUpInside)
        nextButton.addAction(UIAction { [weak self] _ in self?.onNext?() }, for: .touchUpInside)
        shuffle.addAction(UIAction { [weak self] _ in self?.onShuffle?() }, for: .touchUpInside)
        repeatButton.addAction(UIAction { [weak self] _ in self?.onRepeat?() }, for: .touchUpInside)
        favorite.addAction(UIAction { [weak self] _ in self?.onFavorite?() }, for: .touchUpInside)
        slider.onPreview = { [weak self] value in
            self?.displayElapsed(Double(value))
        }
        slider.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.onSeek?(Double(self.slider.value))
        }, for: .valueChanged)
    }

    // Свайп по обложке и названию не должен перехватывать перемотку и кнопки.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if gestureRecognizer.view === self {
            var target = touch.view
            while let view = target, view !== self {
                if view is UIControl || view === slider || view === route { return false }
                target = view.superview
            }
            return true
        }
        let point = touch.location(in: scroll)
        let sliderTop = slider.convert(slider.bounds, to: scroll).minY
        let favoriteFrame = favorite.convert(favorite.bounds, to: scroll)
        return point.y < sliderTop && !favoriteFrame.contains(point)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        return gestureRecognizer.view === scroll && other === scroll.panGestureRecognizer
    }

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
        let velocity = pan.velocity(in: self)
        if pan.view === self {
            let atTop = scroll.contentOffset.y <= -scroll.adjustedContentInset.top + 0.5
            return atTop && velocity.y > abs(velocity.x)
        }
        if pan.view === scroll && pan !== scroll.panGestureRecognizer {
            return abs(velocity.x) > abs(velocity.y)
        }
        return true
    }

    @objc private func pullPlayer(_ pan: UIPanGestureRecognizer) {
        onPullDown?(pan)
    }

    @objc private func dragCover(_ pan: UIPanGestureRecognizer) {
        let x = pan.translation(in: scroll).x
        switch pan.state {
        case .began, .changed:
            artwork.drag(x)
        case .ended:
            let distance = x + pan.velocity(in: scroll).x * 0.12
            let threshold = artwork.bounds.width * 0.28
            if distance < -threshold, artwork.hasNext {
                onNext?()
            } else if distance > threshold, artwork.hasPrevious {
                onSwipeToPrevious?()
            } else {
                artwork.snapBack()
            }
        case .cancelled, .failed:
            artwork.snapBack()
        default: break
        }
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        glow.frame = bounds
    }

    private func setupLayout() {
        addSubview(toolbar)
        close.snp.makeConstraints { make in make.size.equalTo(44) }
        spacer.snp.makeConstraints { make in make.width.equalTo(close) }
        addSubview(scroll)
        toolbar.snp.makeConstraints { make in
            make.top.equalTo(safeAreaLayoutGuide)
            make.leading.trailing.equalTo(safeAreaLayoutGuide).inset(16)
        }
        scroll.snp.makeConstraints { make in
            make.top.equalTo(toolbar.snp.bottom)
            make.leading.trailing.bottom.equalTo(safeAreaLayoutGuide)
        }

        favorite.snp.makeConstraints { make in make.size.equalTo(44) }
        playSlot.addSubview(play)
        play.snp.makeConstraints { make in
            make.size.equalTo(66)
            make.center.equalToSuperview()
        }
        controls.snp.makeConstraints { make in make.height.equalTo(70) }
        route.snp.makeConstraints { make in make.size.equalTo(44) }
        slider.snp.makeConstraints { make in make.height.equalTo(42) }
        scroll.contentLayoutGuide.snp.makeConstraints { make in make.width.equalTo(scroll.frameLayoutGuide) }
        scroll.addSubview(body)
        body.snp.makeConstraints { make in
            make.top.bottom.equalTo(scroll.contentLayoutGuide).inset(14)
            make.centerX.equalTo(scroll.contentLayoutGuide)
            make.width.lessThanOrEqualTo(scroll.frameLayoutGuide.snp.width).offset(-42)
            make.width.equalTo(410).priority(999)
        }
        artwork.snp.makeConstraints { make in make.height.equalTo(artwork.snp.width) }
    }

    // MARK: - Отображение данных

    func displayQueue(_ tracks: [Track], current: Track) {
        queue = tracks
        let actions = tracks.map { track in
            UIAction(title: track.title, subtitle: track.artist, state: track.id == current.id ? .on : .off) { [weak self] _ in
                self?.onSelectTrack?(track)
            }
        }
        queueButton.menu = UIMenu(title: String(localized: "Queue"), children: actions)
    }

    func display(track: Track, liked: Bool, playing: Bool, shuffled: Bool, repeatMode: RepeatMode) {
        artwork.show(track, queue: queue, wrap: repeatMode == .all)
        displayTrack(track)
        displayControls(liked: liked, playing: playing, shuffled: shuffled)
        displayRepeatMode(repeatMode)
    }

    private func displayTrack(_ track: Track) {
        if renderedTrackID != track.id {
            slider.cancelTracking(with: nil)
            renderedTrackID = track.id
            let color = Palette.color(track.color)
            glow.colors = [color.withAlphaComponent(0.48).cgColor, UIColor.black.cgColor,
                           color.withAlphaComponent(0.13).cgColor]
        }
        titleLabel.text = track.title
        artistLabel.text = track.artist
    }

    private func displayControls(liked: Bool, playing: Bool, shuffled: Bool) {
        favorite.setImage(UIImage(systemName: liked ? "heart.fill" : "heart"), for: .normal)
        favorite.accessibilityLabel = liked ? String(localized: "Remove from favorites") : String(localized: "Add to favorites")
        play.setImage(UIImage(systemName: playing ? "pause.fill" : "play.fill"), for: .normal)
        play.accessibilityLabel = playing ? String(localized: "Pause") : String(localized: "Play")
        shuffle.tintColor = shuffled ? Palette.accent : .secondaryLabel
        shuffle.accessibilityValue = shuffled ? String(localized: "On") : String(localized: "Off")
    }

    private func displayRepeatMode(_ repeatMode: RepeatMode) {
        repeatButton.setImage(UIImage(systemName: repeatMode == .one ? "repeat.1" : "repeat"), for: .normal)
        repeatButton.tintColor = repeatMode == .off ? .secondaryLabel : Palette.accent
        switch repeatMode {
        case .off:
            repeatButton.accessibilityValue = String(localized: "Repeat off")
        case .all:
            repeatButton.accessibilityValue = String(localized: "Entire queue")
        case .one:
            repeatButton.accessibilityValue = String(localized: "One track")
        }
    }

    func displayProgress(_ elapsed: Double, duration: Double, isLoading: Bool) {
        guard !slider.isDragging else { return }
        slider.maximumValue = Float(max(duration, 1))
        slider.value = Float(elapsed)
        slider.isEnabled = !isLoading && duration > 0
        displayElapsed(elapsed)
        let total = Self.time(duration.rounded())
        if rightTime.text != total { rightTime.text = total }
    }

    private func displayElapsed(_ elapsed: Double) {
        let time = Self.time(elapsed)
        guard leftTime.text != time else { return }
        leftTime.text = time
        slider.accessibilityValue = time
    }

    private static func time(_ seconds: Double) -> String {
        let seconds = Int(max(0, seconds))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}
