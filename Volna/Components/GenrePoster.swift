import UIKit
import SnapKit

final class GenrePoster: UIView {
    private let image: UIImageView = {
        let view = UIImageView()
        view.contentMode = .scaleAspectFill
        return view
    }()

    private let shade: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.colors = [UIColor.clear.cgColor, UIColor.black.withAlphaComponent(0.88).cgColor]
        layer.locations = [0.61, 1]
        return layer
    }()

    private let title: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 22, weight: .black)
        label.textColor = .white
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.62
        return label
    }()

    let accent: UIColor

    init(name: String) {
        let genre = Genre.find(name)
        accent = Self.color(for: genre)
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        clipsToBounds = true
        layer.cornerRadius = 23
        layer.cornerCurve = .continuous
        if let genre {
            image.image = Self.posters[genre] ?? UIImage(named: genre.poster)
        } else {
            image.image = UIImage(named: "MetalHero")
        }
        title.text = name.uppercased()
        addSubview(image)
        layer.addSublayer(shade)
        addSubview(title)
        image.snp.makeConstraints { make in make.edges.equalToSuperview() }
        title.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(10)
            make.bottom.equalToSuperview().inset(20)
        }
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        shade.frame = bounds
        CATransaction.commit()
    }

    func setFocus(_ value: CGFloat) { title.alpha = value }

    // В исходном изображении два ряда по четыре постера.
    static let posters: [Genre: UIImage] = {
        guard let sheet = UIImage(named: "GenrePosters")?.cgImage else { return [:] }
        let order: [Genre] = [.rock, .hardcore, .heavy, .doom, .thrash, .black, .death, .brutal]
        let width = CGFloat(sheet.width) / 4
        let height = CGFloat(sheet.height) / 2
        var result: [Genre: UIImage] = [:]
        for (index, genre) in order.enumerated() {
            let frame = CGRect(x: CGFloat(index % 4) * width, y: CGFloat(index / 4) * height,
                               width: width, height: height)
            if let part = sheet.cropping(to: frame.insetBy(dx: 3, dy: 3)) {
                result[genre] = UIImage(cgImage: part)
            }
        }
        return result
    }()

    private static func color(for genre: Genre?) -> UIColor {
        switch genre {
        case .rock: return Palette.color("FF5949")
        case .hardcore: return Palette.color("FF9F3B")
        case .heavy: return Palette.color("68ADFF")
        case .doom: return Palette.color("6CE8DD")
        case .black: return Palette.color("B1C8E8")
        case .death: return Palette.color("EF91FF")
        case .brutal: return Palette.color("FFC075")
        case .thrash, nil: return Palette.accent
        }
    }
}
