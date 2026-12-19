import UIKit
import SnapKit

final class StylePickerView: UIView {
    static let lime = UIColor(red: 0.79, green: 0.98, blue: 0.02, alpha: 1)
    var onMove: ((Int) -> Void)?
    var onToggle: (() -> Void)?
    var onPlay: (() -> Void)?
    var onSeek: ((Double) -> Void)? {
        didSet { waveform.onSeek = onSeek }
    }
    var onTune: (() -> Void)?

    private let portrait: UIImageView = {
        let view = UIImageView()
        view.contentMode = .scaleAspectFill
        view.clipsToBounds = true
        return view
    }()
    private let shade: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.colors = [UIColor.black.cgColor, UIColor.clear.cgColor, UIColor.clear.cgColor, UIColor.black.cgColor]
        layer.locations = [0, 0.18, 0.65, 1]
        return layer
    }()
    private let segments: UIStackView = {
        let stack = UIStackView()
        stack.spacing = 5
        stack.distribution = .fillEqually
        return stack
    }()
    private let genreLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont(name: "VolnaRiff", size: 110) ?? .boldSystemFont(ofSize: 74)
        label.textColor = .white
        label.textAlignment = .center
        label.accessibilityTraits = .header
        label.layer.shadowOpacity = 0.45
        label.layer.shadowRadius = 5
        return label
    }()
    private let artistLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 32, weight: .heavy)
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.45
        label.textColor = .white
        return label
    }()
    private let trackLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 18)
        label.textColor = .lightGray
        label.adjustsFontSizeToFitWidth = true
        return label
    }()
    private let play: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = .white
        button.backgroundColor = UIColor(white: 0.15, alpha: 1)
        button.layer.cornerRadius = 24
        return button
    }()
    private let waveform: PreviewWaveform = { PreviewWaveform() }()
    private let tune: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = .white
        button.setTitle(String(localized: "Tune"), for: .normal)
        button.titleLabel?.font = .boldSystemFont(ofSize: 16)
        button.layer.borderColor = UIColor.gray.cgColor
        button.layer.borderWidth = 1
        button.layer.cornerRadius = 24
        return button
    }()
    private let select: UIButton = {
        let button = UIButton(type: .system)
        button.tintColor = .black
        button.backgroundColor = StylePickerView.lime
        button.titleLabel?.font = .boldSystemFont(ofSize: 16)
        button.layer.cornerRadius = 24
        return button
    }()
    private lazy var actions: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [tune, select])
        stack.distribution = .fillEqually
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
        shade.frame = portrait.bounds
        // Сохраняем высоту букв у длинных названий жанров.
        let width = max(1, genreLabel.intrinsicContentSize.width)
        let scaleX = min(1.48, (segments.bounds.width - 16) / width)
        let scaleY = min(1.1, bounds.height / 840)
        genreLabel.transform = CGAffineTransform(scaleX: scaleX, y: scaleY)
    }

    private func setupLayout() {
        let views: [UIView] = [portrait, segments, genreLabel, artistLabel, trackLabel, play, waveform, actions]
        for view in views {
            addSubview(view)
        }
        portrait.layer.addSublayer(shade)
        let safe = safeAreaLayoutGuide
        segments.snp.makeConstraints { make in
            make.top.equalTo(safe).offset(52)
            make.leading.trailing.equalTo(safe).inset(22)
            make.height.equalTo(32)
        }
        genreLabel.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalTo(segments.snp.bottom).offset(48)
        }
        actions.snp.makeConstraints { make in
            make.leading.trailing.equalTo(segments)
            make.bottom.equalTo(safe).inset(18)
            make.height.equalTo(48)
        }
        play.snp.makeConstraints { make in
            make.leading.equalTo(segments)
            make.bottom.equalTo(actions.snp.top).offset(-18)
            make.size.equalTo(48)
        }
        waveform.snp.makeConstraints { make in
            make.leading.equalTo(play.snp.trailing).offset(16)
            make.trailing.equalTo(segments)
            make.centerY.height.equalTo(play)
        }
        trackLabel.snp.makeConstraints { make in
            make.leading.trailing.equalTo(segments)
            make.bottom.equalTo(play.snp.top).offset(-14)
        }
        artistLabel.snp.makeConstraints { make in
            make.leading.trailing.equalTo(segments)
            make.bottom.equalTo(trackLabel.snp.top).offset(-2)
        }
        portrait.snp.makeConstraints { make in
            make.top.equalTo(segments)
            make.bottom.equalTo(trackLabel.snp.bottom)
            make.leading.trailing.equalToSuperview()
        }
    }

    // MARK: - Действия пользователя

    private func setupActions() {
        select.addAction(UIAction { [weak self] _ in self?.onToggle?() }, for: .touchUpInside)
        play.addAction(UIAction { [weak self] _ in self?.onPlay?() }, for: .touchUpInside)
        tune.addAction(UIAction { [weak self] _ in self?.onTune?() }, for: .touchUpInside)
        for (index, preview) in StylePreview.all.enumerated() {
            let button = UIButton()
            button.accessibilityLabel = preview.genre.title
            let line = UIView()
            line.isUserInteractionEnabled = false
            line.layer.cornerRadius = 2
            button.addSubview(line)
            line.snp.makeConstraints { make in
                make.leading.trailing.centerY.equalToSuperview()
                make.height.equalTo(4)
            }
            button.addAction(UIAction { [weak self] _ in self?.onMove?(index - (self?.currentIndex ?? 0)) }, for: .touchUpInside)
            segments.addArrangedSubview(button)
        }
    }

    private var currentIndex = 0

    // MARK: - Отображение данных

    func display(index: Int, selection: [Genre]) {
        if index != currentIndex && !UIAccessibility.isReduceMotionEnabled {
            let fade = CATransition()
            fade.type = .fade
            fade.duration = 0.18
            portrait.layer.add(fade, forKey: "poster")
        }
        currentIndex = index
        let track = StylePreview.all[index]
        portrait.image = UIImage(named: "Artist-" + track.key)
        genreLabel.text = track.genre.title.uppercased()
        artistLabel.text = track.artist
        trackLabel.text = track.title
        waveform.configure(track.bars)
        showSelection(selection)
        setNeedsLayout()
        UIAccessibility.post(notification: .screenChanged, argument: genreLabel)
    }

    func showSelection(_ selection: [Genre]) {
        for (index, button) in segments.arrangedSubviews.enumerated() {
            let selected = selection.contains(StylePreview.all[index].genre)
            let color = index == currentIndex ? UIColor.white : UIColor.white.withAlphaComponent(0.35)
            button.subviews.first?.backgroundColor = selected ? Self.lime : color
            button.accessibilityTraits = selected ? [.button, .selected] : .button
        }
        let selected = selection.contains(StylePreview.all[currentIndex].genre)
        select.setTitle(selected ? "✓  " + String(localized: "Selected") : String(localized: "Select") + "  ＋", for: .normal)
        tune.isEnabled = !selection.isEmpty
    }

    func showPlayback(_ playing: Bool) {
        play.setImage(UIImage(systemName: playing ? "pause.fill" : "play.fill"), for: .normal)
        play.accessibilityLabel = playing ? String(localized: "Pause") : String(localized: "Play")
    }

    func showProgress(_ value: Double) { waveform.display(value) }
}
