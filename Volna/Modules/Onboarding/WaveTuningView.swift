import UIKit
import SnapKit
import Lottie

final class WaveTuningView: UIView {

    private let glow: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.type = .radial
        layer.colors = [OnboardingView.lime.cgColor, UIColor(red: 0.45, green: 0.69, blue: 0, alpha: 1).cgColor, UIColor.black.cgColor]
        layer.locations = [0, 0.44, 1]
        layer.startPoint = CGPoint(x: 0.5, y: 0.36)
        layer.endPoint = CGPoint(x: 1.48, y: 0.84)
        return layer
    }()

    private let vinyl: VinylView = { VinylView() }()
    private let waves: LottieAnimationView = {
        let view = LottieAnimationView()
        view.contentMode = .scaleAspectFill
        view.isUserInteractionEnabled = false
        view.backgroundBehavior = .pauseAndRestore
        return view
    }()
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont(name: "VolnaRiff", size: 47) ?? .boldSystemFont(ofSize: 32)
        label.text = String(localized: "TUNING YOUR\nWAVE")
        label.textAlignment = .center
        label.textColor = .white
        label.numberOfLines = 2
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        label.accessibilityTraits = .header
        return label
    }()
    private let stylesLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 16)
        label.textColor = .lightGray
        label.numberOfLines = 3
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.7
        return label
    }()
    private let progressBar: UIProgressView = {
        let bar = UIProgressView(progressViewStyle: .default)
        bar.progressTintColor = OnboardingView.lime
        bar.trackTintColor = .darkGray
        bar.isAccessibilityElement = false
        return bar
    }()
    private let progressLabel: UILabel = {
        let label = UILabel()
        label.font = .monospacedDigitSystemFont(ofSize: 28, weight: .heavy)
        label.textColor = OnboardingView.lime
        label.textAlignment = .center
        label.accessibilityTraits = .updatesFrequently
        return label
    }()

    // MARK: - Создание и вёрстка

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupLayout()
        // Читаем большой JSON заранее, чтобы не задерживать появление пластинки.
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let animation = LottieAnimation.named("Tuning")
            DispatchQueue.main.async {
                guard let self else { return }
                self.waves.animation = animation
                if !self.isHidden { self.playWaves() }
            }
        }
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        glow.frame = bounds
    }

    private func setupLayout() {
        layer.addSublayer(glow)
        let views: [UIView] = [waves, vinyl, titleLabel, stylesLabel, progressBar, progressLabel]
        for view in views {
            addSubview(view)
        }
        let safe = safeAreaLayoutGuide
        progressBar.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.width.equalTo(safe).multipliedBy(0.65)
            make.bottom.equalTo(safe).inset(38)
            make.height.equalTo(4)
        }
        progressLabel.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.bottom.equalTo(progressBar.snp.top).offset(-16)
        }
        stylesLabel.snp.makeConstraints { make in
            make.leading.trailing.equalTo(safe).inset(22)
            make.bottom.equalTo(progressLabel.snp.top).offset(-34)
        }
        titleLabel.snp.makeConstraints { make in
            make.leading.trailing.equalTo(stylesLabel)
            make.bottom.equalTo(stylesLabel.snp.top).offset(-12)
            make.height.equalTo(safe.snp.height).multipliedBy(0.15)
        }
        vinyl.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.width.equalTo(safe).multipliedBy(0.8).priority(750)
            make.width.lessThanOrEqualTo(safe).multipliedBy(0.8)
            make.height.equalTo(vinyl.snp.width)
            make.top.greaterThanOrEqualTo(safe).offset(12)
            make.bottom.lessThanOrEqualTo(titleLabel.snp.top).offset(-12)
            make.centerY.equalToSuperview().multipliedBy(0.72).priority(500)
        }
        waves.snp.makeConstraints { make in
            make.center.equalTo(vinyl)
            make.width.equalToSuperview()
            make.height.equalTo(vinyl)
        }
    }

    // MARK: - Отображение данных

    func display(_ genres: [Genre]) {
        showProgress(0)
        stylesLabel.text = genres.map(\.title).joined(separator: " · ")
        vinyl.spin()
        playWaves()
        UIAccessibility.post(notification: .screenChanged, argument: titleLabel)
    }

    private func playWaves() {
        guard waves.animation != nil else { return }
        if UIAccessibility.isReduceMotionEnabled { waves.currentProgress = 0.4 }
        else { waves.play(fromProgress: 0, toProgress: 1) }
    }

    func showProgress(_ progress: Double) {
        progressLabel.text = "\(Int(progress * 100))%"
        progressBar.progress = Float(progress)
    }
}
