import SnapKit
import UIKit

final class GenrePoster: UIButton {
    private let shade: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.startPoint = CGPoint(x: 0, y: 0.85)
        layer.endPoint = CGPoint(x: 0.95, y: 0.35)
        layer.colors = [UIColor.black.cgColor, UIColor.black.withAlphaComponent(0.64).cgColor, UIColor.clear.cgColor]
        layer.locations = [0, 0.46, 1]
        return layer
    }()

    private let image: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        imageView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return imageView
    }()

    private let label: UILabel = {
        let label = UILabel()
        label.textColor = .white
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        let font: UIFont
        if #available(iOS 16, *) {
            font = .systemFont(ofSize: 21, weight: .black, width: .compressed)
        } else {
            font = .systemFont(ofSize: 15, weight: .black)
        }
        label.font = UIFontMetrics(forTextStyle: .headline).scaledFont(for: font, maximumPointSize: 29)
        label.adjustsFontForContentSizeCategory = true
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }()

    private let check: UIImageView = {
        let view = UIImageView(image: UIImage(systemName: "checkmark.circle.fill"))
        view.tintColor = Palette.accent
        view.backgroundColor = .black
        view.layer.cornerRadius = 11
        view.isHidden = true
        return view
    }()

    func markSelected(_ selected: Bool) {
        check.isHidden = !selected
        layer.borderWidth = selected ? 2 : 0.6
        layer.borderColor = (selected ? Palette.accent : UIColor.white.withAlphaComponent(0.19)).cgColor
        accessibilityTraits = selected ? [.button, .selected] : .button
    }

    init(genre: String) {
        super.init(frame: .zero)
        accessibilityLabel = genre
        backgroundColor = .black
        clipsToBounds = true
        layer.cornerRadius = 9
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.6
        layer.borderColor = UIColor.white.withAlphaComponent(0.19).cgColor
        let imageName = Genre.find(genre)?.poster ?? "MetalHero"
        image.image = UIImage(named: imageName)
        label.text = genre.uppercased()
        setupLayout()
    }

    private func setupLayout() {
        addSubview(image)
        image.snp.makeConstraints { make in make.edges.equalToSuperview() }
        image.layer.addSublayer(shade)
        addSubview(check)
        check.snp.makeConstraints { make in
            make.top.trailing.equalToSuperview().inset(7)
            make.size.equalTo(22)
        }
        addSubview(label)
        label.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(11)
            make.trailing.equalToSuperview().inset(10)
            make.bottom.equalToSuperview().inset(10)
            make.top.greaterThanOrEqualToSuperview().offset(12)
        }
        snp.makeConstraints { make in
            make.height.greaterThanOrEqualTo(80)
            make.height.equalTo(snp.width).multipliedBy(0.51).priority(750)
            make.height.lessThanOrEqualTo(150).priority(751)
        }
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        shade.frame = bounds
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.65 : 1 }
    }
}
