import UIKit

final class GenreWaveView: UIView {
    enum Style { case header, bars }
    private let style: Style
    private let shape = CAShapeLayer()

    init(style: Style) {
        self.style = style
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        shape.fillColor = nil
        shape.strokeColor = OnboardingView.lime.cgColor
        shape.lineWidth = style == .header ? 0.65 : 1.8
        shape.lineCap = .round
        shape.opacity = style == .header ? 0.46 : 1
        layer.addSublayer(shape)
        NotificationCenter.default.addObserver(self, selector: #selector(animateWave),
            name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard shape.bounds.size != bounds.size else { return }
        shape.frame = bounds
        animateWave()
    }

    override var isHidden: Bool {
        didSet {
            if oldValue != isHidden { animateWave() }
        }
    }

    @objc private func animateWave() {
        shape.removeAnimation(forKey: "wave")
        guard !isHidden, bounds.width > 0 else { return }
        shape.path = path(phase: 0)
        guard !UIAccessibility.isReduceMotionEnabled else { return }

        // Core Animation плавно меняет форму между готовыми кадрами.
        var frames: [CGPath] = []
        for index in 0...24 {
            frames.append(path(phase: CGFloat(index) * .pi / 12))
        }
        let animation = CAKeyframeAnimation(keyPath: "path")
        animation.values = frames
        animation.duration = style == .header ? 5 : 1.7
        animation.repeatCount = .infinity
        shape.add(animation, forKey: "wave")
    }

    private func path(phase: CGFloat) -> CGPath {
        let path = CGMutablePath()
        switch style {
        case .header:
            for index in 0..<30 {
                let t = CGFloat(index) / 29
                path.move(to: CGPoint(x: 0, y: 44 + 36 * t))
                for point in 1...64 {
                    let x = CGFloat(point) / 64
                    let offset = sin(8 * x - phase + 3 * t) * 31 + sin(13 * x + phase + 2 * t) * 8
                    let y = 44 + 36 * t + x * offset
                    path.addLine(to: CGPoint(x: bounds.width * x, y: y))
                }
            }
        case .bars:
            let count = max(2, Int(bounds.width / 2.7))
            for index in 0..<count {
                let t = CGFloat(index) / CGFloat(count - 1)
                let amplitude = abs(sin(9 * t + phase) * cos(14 * t - phase))
                let height = 1.4 + amplitude * 12 * sin(.pi * t)
                let x = bounds.width * t
                path.move(to: CGPoint(x: x, y: bounds.midY - height))
                path.addLine(to: CGPoint(x: x, y: bounds.midY + height))
            }
        }
        return path
    }
}
