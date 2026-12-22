import UIKit
import SnapKit
import Lottie

// MARK: - Фон сцены

final class BandStageView: UIView, UIScrollViewDelegate {
    let pages: UIScrollView = {
        let view = HorizontalStrip()
        view.isPagingEnabled = true
        view.showsHorizontalScrollIndicator = false
        view.showsVerticalScrollIndicator = false
        view.contentInsetAdjustmentBehavior = .never
        view.bounces = false
        return view
    }()
    private let waves: LottieAnimationView = {
        let view = LottieAnimationView()
        view.contentMode = .scaleAspectFill
        view.isUserInteractionEnabled = false
        view.backgroundBehavior = .pauseAndRestore
        view.loopMode = .autoReverse
        view.animationSpeed = 0.72
        view.alpha = 0.48
        return view
    }()
    private let glow: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.type = .radial
        layer.startPoint = CGPoint(x: 0.5, y: 0.4)
        layer.endPoint = CGPoint(x: 1.18, y: 0.98)
        return layer
    }()
    // Единый градиент закрывает и нижний край фото, и свечение за ним.
    private let stageFade: CAGradientLayer = {
        let layer = CAGradientLayer()
        let color = Palette.background
        layer.colors = [color.withAlphaComponent(0).cgColor,
                        color.withAlphaComponent(0.13).cgColor,
                        color.withAlphaComponent(0.52).cgColor,
                        color.withAlphaComponent(0.90).cgColor,
                        color.cgColor, color.cgColor]
        return layer
    }()
    private let panels = [BandPanel(), BandPanel(), BandPanel()]
    private var displayed: [Track] = []
    private var pageSize = CGSize.zero
    var onBrowse: ((Track) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        layer.addSublayer(glow)
        addSubview(waves)
        addSubview(pages)
        layer.addSublayer(stageFade)
        pages.delegate = self
        for panel in panels { pages.addSubview(panel) }
        waves.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            make.centerY.equalTo(pages.snp.centerY).offset(-28)
            make.height.equalTo(pages)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(updateMotion),
            name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let animation = LottieAnimation.named("Tuning")
            DispatchQueue.main.async {
                self?.waves.animation = animation
                self?.updateMotion()
            }
        }
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        glow.frame = bounds
        let start = pages.frame.minY + pages.bounds.height * 0.53
        let height = max(1, bounds.height - start)
        let end = max(0, min(1, (pages.frame.maxY - start - 3) / height))
        stageFade.frame = CGRect(x: 0, y: start, width: bounds.width, height: height)
        stageFade.locations = [0, end * 0.25, end * 0.52, end * 0.8, end, 1].map { NSNumber(value: Double($0)) }
        CATransaction.commit()
        guard pageSize != pages.bounds.size else { return }
        pageSize = pages.bounds.size
        pages.contentSize = CGSize(width: pageSize.width * 3, height: pageSize.height)
        for (index, panel) in panels.enumerated() {
            panel.frame = CGRect(x: CGFloat(index) * pageSize.width, y: 0,
                                 width: pageSize.width, height: pageSize.height)
        }
        centerPage()
    }

    func display(_ track: Track?, tracks: [Track]) {
        guard let track else {
            displayed = []
            pages.isHidden = true
            glow.colors = nil
            updateMotion()
            return
        }
        let items = HomeViewModel.bandPages(current: track, tracks: tracks)
        guard items != displayed else { return }
        displayed = items
        pages.isHidden = false
        pages.isScrollEnabled = items[0].id != track.id
        for index in [1, 0, 2] { panels[index].show(items[index]) }
        centerPage()
        let color = Palette.color(track.color)
        glow.colors = [color.withAlphaComponent(0.94).cgColor, Palette.background.cgColor]
        updateMotion()
    }

    private func centerPage() {
        pages.setContentOffset(CGPoint(x: pageSize.width, y: 0), animated: false)
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) { finishSwipe() }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate { finishSwipe() }
    }

    private func finishSwipe() {
        guard pageSize.width > 0 else { return }
        let index = Int((pages.contentOffset.x / pageSize.width).rounded())
        guard index != 1, displayed.indices.contains(index) else { return }
        let target = displayed[index]
        onBrowse?(target)
        if displayed.indices.contains(1), displayed[1].id != target.id { centerPage() }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        updateMotion()
    }

    @objc private func updateMotion() {
        if window == nil || displayed.isEmpty || UIAccessibility.isReduceMotionEnabled {
            waves.pause()
            waves.currentProgress = 0.38
        } else if waves.animation != nil && !waves.isAnimationPlaying {
            waves.play()
        }
    }
}
