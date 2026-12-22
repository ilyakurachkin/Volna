import UIKit
import SnapKit

final class ReleaseCard: UIView {
    let track: Track
    var onPlay: (() -> Void)?

    private let cover: ArtworkView = {
        ArtworkView(cornerRadius: 15)
    }()

    private let shade: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.colors = [UIColor.clear.cgColor, UIColor.black.withAlphaComponent(0.65).cgColor,
                        UIColor.black.withAlphaComponent(0.96).cgColor]
        layer.locations = [0.2, 0.63, 1]
        return layer
    }()

    private let artistLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 11, weight: .medium)
        label.textColor = UIColor(white: 0.88, alpha: 1)
        label.numberOfLines = 2
        return label
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .bold)
        label.textColor = .white
        label.numberOfLines = 2
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.85
        label.lineBreakMode = .byTruncatingTail
        return label
    }()

    init(track: Track) {
        self.track = track
        super.init(frame: .zero)
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = String(localized: "Play ") + track.title + ", " + track.artist
        cover.display(track)
        titleLabel.text = track.title
        artistLabel.text = track.artist
        setupLayout()
    }

    private func setupLayout() {
        addSubview(cover)
        cover.layer.addSublayer(shade)
        cover.addSubview(titleLabel)
        cover.addSubview(artistLabel)
        cover.snp.makeConstraints { make in make.edges.equalToSuperview() }
        artistLabel.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview().inset(8)
        }
        titleLabel.snp.makeConstraints { make in
            make.leading.trailing.equalTo(artistLabel)
            make.bottom.equalTo(artistLabel.snp.top).offset(-2)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        shade.frame = cover.bounds
    }

    required init?(coder: NSCoder) { nil }

    override func accessibilityActivate() -> Bool {
        onPlay?()
        return true
    }

    func positionOnArc(_ distance: CGFloat) {
        let tilt = UIAccessibility.isReduceMotionEnabled ? 0 : distance * 0.12
        let scale = 1 - abs(distance) * 0.09
        cover.transform = CGAffineTransform(rotationAngle: tilt).scaledBy(x: scale, y: scale)
    }
}
