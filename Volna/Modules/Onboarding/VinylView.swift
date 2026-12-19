import UIKit
import SnapKit

final class VinylView: UIView {
    private let label: UIImageView = {
        let view = UIImageView(image: UIImage(named: "Wordmark")?.withRenderingMode(.alwaysTemplate))
        view.tintColor = .black
        view.contentMode = .scaleAspectFit
        return view
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        contentMode = .redraw
        layer.shadowOpacity = 0.6
        layer.shadowRadius = 18
        layer.shadowOffset = CGSize(width: 0, height: 8)
        addSubview(label)
        label.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.centerY.equalToSuperview().multipliedBy(0.90)
            make.width.equalToSuperview().multipliedBy(0.23)
            make.height.equalToSuperview().multipliedBy(0.09)
        }
    }

    required init?(coder: NSCoder) { nil }

    func spin() {
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let rotation = CABasicAnimation(keyPath: "transform.rotation.z")
        rotation.toValue = 2 * Double.pi
        rotation.duration = 6
        rotation.repeatCount = .infinity
        layer.add(rotation, forKey: "spin")
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        let radius = bounds.width / 2
        let center = CGPoint(x: radius, y: radius)
        context.setFillColor(UIColor.black.cgColor)
        context.fillEllipse(in: bounds)
        // Два отражения света и тонкие канавки винила.
        context.setLineWidth(1.4)
        for degree in 0..<360 {
            let angle = CGFloat(degree) * .pi / 180
            let shine = pow(abs(cos(angle + 0.86)), 14)
            context.setStrokeColor(UIColor(white: 0.06 + 0.31 * shine, alpha: 1).cgColor)
            context.move(to: center)
            context.addLine(to: CGPoint(x: radius + cos(angle) * (radius - 4),
                                        y: radius + sin(angle) * (radius - 4)))
            context.strokePath()
        }
        for inset in stride(from: CGFloat(5), to: radius * 0.62, by: 2) {
            context.setLineWidth(Int(inset) % 26 == 5 ? 2 : 0.7)
            context.setStrokeColor(UIColor.black.withAlphaComponent(0.58).cgColor)
            context.strokeEllipse(in: bounds.insetBy(dx: inset, dy: inset))
        }
        let edge = radius * 0.66
        context.setFillColor(UIColor.black.cgColor)
        context.fillEllipse(in: bounds.insetBy(dx: edge - 6, dy: edge - 6))
        context.setFillColor(StylePickerView.lime.cgColor)
        context.fillEllipse(in: bounds.insetBy(dx: edge, dy: edge))
        context.setFillColor(UIColor.black.cgColor)
        context.fillEllipse(in: bounds.insetBy(dx: radius - 4, dy: radius - 4))
    }
}
