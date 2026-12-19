import Lottie
import SnapKit
import UIKit

final class OnboardingView: UIView {
    private let picker: StylePickerView = {
        let view = StylePickerView()
        view.isHidden = true
        return view
    }()

    private let tuning: WaveTuningView = {
        let view = WaveTuningView()
        view.isHidden = true
        return view
    }()

    private let logo: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = .white
        button.setImage(UIImage(named: "Wordmark")?.withRenderingMode(.alwaysTemplate), for: .normal)
        button.imageView?.contentMode = .scaleAspectFit
        button.accessibilityLabel = String(localized: "Back")
        button.isHidden = true
        return button
    }()

    var onMove: ((Int) -> Void)?
    var onToggle: (() -> Void)?
    var onPlay: (() -> Void)?
    var onSeek: ((Double) -> Void)?
    var onTune: (() -> Void)?
    var onNext: (() -> Void)?
    var onSkip: (() -> Void)?
    var onSound: (() -> Void)?
    var onBack: (() -> Void)?

    private let animation: LottieAnimationView = {
        let view = LottieAnimationView()
        view.loopMode = .loop
        view.backgroundBehavior = .pauseAndRestore
        view.contentMode = .scaleAspectFit
        // Если места мало, уменьшаем анимацию, чтобы описание осталось над кнопкой.
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        view.isUserInteractionEnabled = false
        return view
    }()

    private let sound: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = .white
        return button
    }()

    private let skip: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = .white
        button.setTitle(String(localized: "Skip"), for: .normal)
        return button
    }()

    private let pages: UIPageControl = {
        let control = UIPageControl()
        control.isUserInteractionEnabled = false
        control.pageIndicatorTintColor = .darkGray
        return control
    }()

    private let headline: RiffHeadline = {
        let label = RiffHeadline()
        label.textColor = .white
        label.font = UIFont(name: "VolnaRiff", size: 40) ?? .boldSystemFont(ofSize: 36)
        label.numberOfLines = 0
        label.accessibilityTraits = .header
        return label
    }()

    private let detail: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = UIColor(white: 0.8, alpha: 1)
        label.numberOfLines = 0
        label.setContentCompressionResistancePriority(.required, for: .vertical)
        return label
    }()

    private let nextButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitleColor(.black, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .bold)
        button.layer.cornerRadius = 16
        button.layer.cornerCurve = .continuous
        return button
    }()

    private let scroll: UIScrollView = {
        let view = UIScrollView()
        view.showsVerticalScrollIndicator = false
        return view
    }()

    private lazy var copyStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [headline, detail])
        stack.axis = .vertical
        stack.spacing = 12
        return stack
    }()

    // MARK: - Создание и вёрстка

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        setupLayout()
        setupActions()
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        let width = scroll.bounds.width
        guard width > 0 else { return }
        let size = min(60, floor(width / 6.35))
        if headline.font.pointSize != size {
            headline.font = UIFont(name: "VolnaRiff", size: size) ?? .boldSystemFont(ofSize: size)
        }
    }

    private func setupLayout() {
        let views: [UIView] = [animation, pages, skip, scroll, nextButton, picker, tuning, logo, sound]
        for view in views {
            addSubview(view)
        }
        positionSound(intro: true)
        pages.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalTo(sound)
        }
        skip.snp.makeConstraints { make in
            make.centerY.equalTo(sound)
            make.trailing.equalTo(safeAreaLayoutGuide).inset(22)
            make.height.equalTo(48)
        }
        nextButton.snp.makeConstraints { make in
            make.leading.trailing.equalTo(safeAreaLayoutGuide).inset(24)
            make.height.equalTo(56)
            make.bottom.equalTo(safeAreaLayoutGuide).inset(16)
        }
        picker.snp.makeConstraints { make in make.edges.equalToSuperview() }
        tuning.snp.makeConstraints { make in make.edges.equalToSuperview() }
        logo.snp.makeConstraints { make in
            make.leading.equalTo(nextButton)
            make.centerY.equalTo(sound)
            make.width.equalTo(96)
            make.height.equalTo(44)
        }
        scroll.addSubview(copyStack)
        copyStack.snp.makeConstraints { make in
            make.edges.equalTo(scroll.contentLayoutGuide)
            make.width.equalTo(scroll.frameLayoutGuide)
        }
        scroll.snp.makeConstraints { make in
            make.leading.trailing.equalTo(nextButton)
            make.bottom.equalTo(nextButton.snp.top).offset(-24)
            make.height.equalTo(copyStack.snp.height).priority(999)
            make.height.lessThanOrEqualTo(safeAreaLayoutGuide.snp.height).multipliedBy(0.42)
        }
        animation.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            make.top.equalTo(sound.snp.bottom)
            make.bottom.equalTo(scroll.snp.top).offset(-8)
        }
    }

    // MARK: - Действия пользователя

    private func setupActions() {
        logo.addAction(UIAction { [weak self] _ in self?.onBack?() }, for: .touchUpInside)
        picker.onMove = { [weak self] delta in self?.onMove?(delta) }
        picker.onToggle = { [weak self] in self?.onToggle?() }
        picker.onPlay = { [weak self] in self?.onPlay?() }
        picker.onSeek = { [weak self] value in self?.onSeek?(value) }
        picker.onTune = { [weak self] in self?.onTune?() }
        tuning.onPlay = picker.onPlay
        nextButton.addAction(UIAction { [weak self] _ in self?.onNext?() }, for: .touchUpInside)
        skip.addAction(UIAction { [weak self] _ in self?.onSkip?() }, for: .touchUpInside)
        sound.addAction(UIAction { [weak self] _ in self?.onSound?() }, for: .touchUpInside)
        for direction in [UISwipeGestureRecognizer.Direction.left, .right] {
            let swipe = UISwipeGestureRecognizer(target: self, action: #selector(swiped))
            swipe.direction = direction
            swipe.delegate = self
            addGestureRecognizer(swipe)
        }
    }

    @objc private func swiped(_ gesture: UISwipeGestureRecognizer) {
        guard tuning.isHidden else { return }
        if !picker.isHidden {
            onMove?(gesture.direction == .left ? 1 : -1)
            return
        }
        if gesture.direction == .left { onNext?() } else { onBack?() }
    }

    // MARK: - Отображение данных

    func display(_ page: OnboardingPage, index: Int, count: Int) {
        picker.isHidden = true
        nextButton.isHidden = false
        logo.isHidden = true
        positionSound(intro: true)
        animation.isHidden = false
        scroll.isHidden = false
        pages.isHidden = false
        nextButton.isEnabled = true
        nextButton.alpha = 1
        skip.setTitle(String(localized: "Skip"), for: .normal)
        let last = index == count - 1
        skip.isHidden = last
        pages.numberOfPages = count
        pages.currentPage = index
        pages.currentPageIndicatorTintColor = page.color
        headline.text = page.title
        detail.text = page.message
        scroll.contentOffset = .zero
        nextButton.backgroundColor = page.color
        nextButton.setTitle(last ? String(localized: "Start listening") : String(localized: "Next"), for: .normal)
        let suffix = Bundle.main.preferredLocalizations.first == "ru" ? "" : "EN"
        animation.animation = LottieAnimation.named(page.animation + suffix)
        // Заголовок нарисован внутри анимации. Обычная метка остаётся запасным вариантом.
        headline.isHidden = animation.animation != nil
        animation.isAccessibilityElement = headline.isHidden
        animation.accessibilityLabel = page.title
        animation.accessibilityTraits = .header
        if UIAccessibility.isReduceMotionEnabled {
            animation.currentProgress = 0.25
        } else {
            animation.play()
        }
        UIAccessibility.post(notification: .screenChanged, argument: headline.isHidden ? animation : headline)
    }

    private func positionSound(intro: Bool) {
        sound.snp.remakeConstraints { make in
            make.top.equalTo(safeAreaLayoutGuide).offset(4)
            make.size.equalTo(48)
            if intro { make.leading.equalTo(safeAreaLayoutGuide).offset(16) }
            else { make.trailing.equalTo(safeAreaLayoutGuide).inset(16) }
        }
    }

    func showPicker(index: Int, selection: [Genre]) {
        animation.stop()
        guard picker.isHidden else {
            picker.display(index: index, selection: selection)
            return
        }
        for view in [animation, scroll, pages, skip, nextButton, tuning] {
            view.isHidden = true
        }
        logo.isHidden = false
        positionSound(intro: false)
        picker.isHidden = false
        picker.display(index: index, selection: selection)
    }

    func showSelection(_ genres: [Genre]) { picker.showSelection(genres) }
    func showProgress(_ value: Double) { picker.showProgress(value) }

    func showPlayback(_ playing: Bool) {
        picker.showPlayback(playing)
        tuning.showPlayback(playing)
    }

    func showTuningProgress(_ percent: Int) {
        tuning.showProgress(percent)
    }

    func showTuning(_ selection: [Genre], track: StylePreview) {
        picker.isHidden = true
        logo.isUserInteractionEnabled = false
        logo.isAccessibilityElement = false
        tuning.isHidden = false
        tuning.display(selection, track: track)
    }

    func showSound(muted: Bool) {
        sound.setImage(UIImage(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill"), for: .normal)
        sound.accessibilityLabel = muted ? String(localized: "Unmute music") : String(localized: "Mute music")
    }
}

extension OnboardingView: UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        !(touch.view is PreviewWaveform)
    }
}
