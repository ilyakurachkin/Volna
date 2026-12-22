import SnapKit
import UIKit

final class MiniPlayerView: UIView {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 2
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.isAccessibilityElement = false
        return label
    }()

    private let artwork: ArtworkView = {
        ArtworkView(cornerRadius: 8)
    }()

    private let progress: UIView = {
        let view = UIView()
        view.backgroundColor = Palette.accent.withAlphaComponent(0.17)
        view.isUserInteractionEnabled = false
        return view
    }()
    private var fraction: CGFloat = 0

    private let open: UIButton = {
        UIButton(type: .system)
    }()

    private let toggle: UIButton = {
        symbolButton("play.fill", label: String(localized: "Play"), size: 19)
    }()

    private let skip: UIButton = {
        symbolButton("forward.end.fill", label: String(localized: "Next track"), size: 17)
    }()

    private var renderedTrackID: String?
    var onOpen: (() -> Void)?
    var onSkip: (() -> Void)?
    var onToggle: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        if #unavailable(iOS 26.0) {
            backgroundColor = Palette.surface
            layer.cornerRadius = 14
            layer.borderWidth = 1 / UIScreen.main.scale
            layer.borderColor = UIColor.separator.cgColor
        }

        setupLayout()
        setupActions()
    }

    private func setupLayout() {
        addSubview(artwork)
        addSubview(titleLabel)
        addSubview(open)
        addSubview(toggle)
        addSubview(skip)
        clipsToBounds = true
        insertSubview(progress, at: 0)
        skip.snp.makeConstraints { make in
            make.trailing.equalToSuperview().inset(8)
            make.centerY.equalToSuperview()
            make.size.equalTo(44)
        }
        artwork.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(10)
            make.centerY.equalToSuperview()
            make.size.equalTo(34)
        }
        titleLabel.snp.makeConstraints { make in
            make.height.lessThanOrEqualToSuperview().offset(-10)
            make.leading.equalTo(artwork.snp.trailing).offset(10)
            make.trailing.equalTo(toggle.snp.leading).offset(-4)
            make.centerY.equalToSuperview()
        }
        toggle.snp.makeConstraints { make in
            make.trailing.equalTo(skip.snp.leading)
            make.centerY.equalToSuperview()
            make.size.equalTo(44)
        }
        open.snp.makeConstraints { make in
            make.top.bottom.leading.equalToSuperview()
            make.trailing.equalTo(toggle.snp.leading)
        }
    }

    private func setupActions() {
        skip.addAction(UIAction { [weak self] _ in self?.onSkip?() }, for: .touchUpInside)
        open.addAction(UIAction { [weak self] _ in self?.onOpen?() }, for: .touchUpInside)
        toggle.addAction(UIAction { [weak self] _ in self?.onToggle?() }, for: .touchUpInside)
    }

    required init?(coder: NSCoder) { nil }

    func displayProgress(_ elapsed: Double, duration: Double) {
        let value = duration > 0 ? elapsed / duration : 0
        fraction = value.isFinite ? CGFloat(min(1, max(0, value))) : 0
        updateFill()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if #available(iOS 26.0, *) { layer.cornerRadius = bounds.height / 2 }
        updateFill()
    }

    private func updateFill() {
        progress.frame = CGRect(x: 0, y: 0, width: bounds.width * fraction, height: bounds.height)
    }

    func update(track: Track?, playing: Bool) {
        if let track {
            titleLabel.text = "\(track.title)\n\(track.artist)"
            open.accessibilityLabel = String(format: String(localized: "Open player, %@"), track.title)
        } else {
            titleLabel.text = nil
            open.accessibilityLabel = nil
        }
        toggle.setImage(UIImage(systemName: playing ? "pause.fill" : "play.fill"), for: .normal)
        toggle.accessibilityLabel = playing ? String(localized: "Pause") : String(localized: "Play")
        if track?.id != renderedTrackID {
            renderedTrackID = track?.id
            artwork.display(track)
        }
    }
}
