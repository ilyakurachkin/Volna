import SnapKit
import UIKit

final class PlaylistPoster: UIButton {
    static func theme(at index: Int) -> Genre {
        let themes: [Genre] = [.thrash, .doom, .brutal, .black, .heavy, .death, .rock, .hardcore]
        return themes[index % themes.count]
    }

    private let artwork: UIImageView = {
        let view = UIImageView()
        view.contentMode = .scaleAspectFill
        view.clipsToBounds = true
        return view
    }()

    private let shade: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.colors = [UIColor.clear.cgColor, UIColor.black.withAlphaComponent(0.85).cgColor, Palette.background.cgColor]
        layer.locations = [0.35, 0.77, 1]
        return layer
    }()

    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 18, weight: .heavy)
        label.numberOfLines = 2
        label.textColor = .white
        return label
    }()

    private let countLabel: UILabel = {
        let label = UILabel()
        label.font = .boldSystemFont(ofSize: 13)
        label.textColor = .lightGray
        return label
    }()

    init(title: String, subtitle: String, genre: Genre) {
        super.init(frame: .zero)
        layer.cornerRadius = 18
        clipsToBounds = true
        artwork.image = GenrePoster.posters[genre]
        nameLabel.text = title
        countLabel.text = subtitle
        accessibilityLabel = title
        accessibilityValue = subtitle
        setupLayout()
    }

    required init?(coder: NSCoder) { nil }

    private func setupLayout() {
        addSubview(artwork)
        artwork.layer.addSublayer(shade)
        artwork.snp.makeConstraints { make in make.edges.equalToSuperview() }
        let labels = UIStackView(arrangedSubviews: [nameLabel, countLabel])
        labels.axis = .vertical
        labels.spacing = 4
        labels.isUserInteractionEnabled = false
        addSubview(labels)
        labels.snp.makeConstraints { make in
            make.left.right.bottom.equalToSuperview().inset(12)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        shade.frame = artwork.bounds
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.72 : 1 }
    }
}
