import UIKit
import SnapKit

// MARK: - Группа перед анимацией

final class BandPanel: UIView {
    private let title: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 61, weight: .black)
        label.textColor = .white
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.25
        label.accessibilityTraits = .header
        label.layer.shadowOpacity = 0.55
        label.layer.shadowRadius = 7
        return label
    }()
    private let photo: UIImageView = {
        let view = UIImageView()
        view.contentMode = .scaleAspectFit
        return view
    }()
    private let silhouette = CAShapeLayer()
    private let portraits = [
        "three days grace": "rock", "terror": "hard", "judas priest": "heavy",
        "amorphis": "doom", "slayer": "thrash", "immortal": "black",
        "death": "death", "extermination dismemberment": "brutal"
    ]
    private var assetName: String?

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        addSubview(title)
        addSubview(photo)
        photo.layer.mask = silhouette
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        title.frame = CGRect(x: 12, y: 0, width: bounds.width - 24, height: 66)
        guard let assetName, bounds.width > 0 else { return }
        let points = BandOutline.ridge(assetName)
        let top = stride(from: 1, to: points.count, by: 2).map { index in points[index] }.min() ?? 0
        let scale = bounds.width / 768
        let height = 960 * scale
        photo.frame = CGRect(x: 0, y: 55 - top * scale, width: bounds.width, height: height)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        silhouette.frame = photo.bounds
        silhouette.path = BandOutline.path(assetName, size: photo.bounds.size)
        CATransaction.commit()
    }

    func show(_ track: Track) {
        title.text = track.artist
        let name = track.artist.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let key = portraits[name]
        guard key != assetName else { return }
        assetName = key
        photo.image = key.flatMap { name in UIImage(named: "Artist-" + name) }
        setNeedsLayout()
    }
}
