import UIKit
import SnapKit

final class GenreCarousel: UIView, UIGestureRecognizerDelegate {
    private let glow: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.type = .radial
        layer.startPoint = CGPoint(x: 0.5, y: 0.55)
        layer.endPoint = CGPoint(x: 1, y: 1)
        return layer
    }()
    private var posters: [GenrePoster] = []
    private var selected = 0
    private var step: CGFloat { min(bounds.width * 0.59, 240) }
    var onSelect: ((Int) -> Void)?
    var onOpen: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        layer.addSublayer(glow)
        isAccessibilityElement = true
        accessibilityTraits = [.adjustable, .button]
        accessibilityLabel = String(localized: "Genres")
        let pan = UIPanGestureRecognizer(target: self, action: #selector(drag))
        pan.maximumNumberOfTouches = 1
        pan.delegate = self
        addGestureRecognizer(pan)
        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
        tap.require(toFail: pan)
        addGestureRecognizer(tap)
    }

    required init?(coder: NSCoder) { nil }

    func configure(_ names: [String]) {
        for poster in posters { poster.removeFromSuperview() }
        posters.removeAll()
        selected = 0
        for name in names {
            let poster = GenrePoster(name: name)
            posters.append(poster)
            addSubview(poster)
        }
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        glow.frame = bounds
        CATransaction.commit()
        for poster in posters {
            poster.bounds = CGRect(x: 0, y: 0, width: step, height: step * 264 / 216)
        }
        if !isDragging { positionPosters(offset: 0) }
    }

    private var isDragging = false

    @discardableResult
    func select(_ index: Int, animated: Bool) -> UIColor {
        guard posters.indices.contains(index) else { return Palette.accent }
        selected = index
        let color = posters[index].accent
        let motion = animated && !UIAccessibility.isReduceMotionEnabled
        CATransaction.begin()
        CATransaction.setAnimationDuration(motion ? 0.32 : 0)
        glow.colors = [color.withAlphaComponent(0.42).cgColor, color.withAlphaComponent(0).cgColor]
        CATransaction.commit()
        UIView.animate(withDuration: motion ? 0.32 : 0, delay: 0,
                       options: [.curveEaseOut, .beginFromCurrentState, .allowUserInteraction]) {
            self.positionPosters(offset: 0)
        }
        return color
    }

    private func positionPosters(offset: CGFloat) {
        guard step > 0 else { return }
        let middle = bounds.midX
        for (index, poster) in posters.enumerated() {
            var distance = CGFloat(index - selected) + offset
            let count = CGFloat(posters.count)
            if distance > count / 2 { distance -= count }
            if distance < -count / 2 { distance += count }
            let edge = min(1, abs(distance))
            let angle = UIAccessibility.isReduceMotionEnabled ? 0 : distance * 0.17
            let scale = 1 - edge * 0.1
            poster.layer.zPosition = 2 - abs(distance)
            poster.center = CGPoint(x: middle + distance * step * 0.94,
                                    y: bounds.height * 0.45 + edge * step * 0.17)
            poster.transform = CGAffineTransform(rotationAngle: angle).scaledBy(x: scale, y: scale)
            poster.alpha = abs(distance) >= 1.65 ? 0 : 1 - edge * 0.36
            poster.setFocus(1 - edge)
        }
    }

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
        let v = pan.velocity(in: self)
        return abs(v.x) > abs(v.y)
    }

    @objc private func drag(_ pan: UIPanGestureRecognizer) {
        guard step > 0 else { return }
        let x = pan.translation(in: self).x
        switch pan.state {
        case .began, .changed:
            isDragging = true
            positionPosters(offset: min(1, max(-1, x / (step * 0.94))))
        case .ended:
            isDragging = false
            let projected = x + pan.velocity(in: self).x * 0.12
            if abs(projected) > step * 0.24 { move(projected < 0 ? 1 : -1) }
            else { select(selected, animated: true) }
        case .cancelled, .failed:
            isDragging = false
            select(selected, animated: true)
        default: break
        }
    }

    @objc private func tapped(_ tap: UITapGestureRecognizer) {
        let x = tap.location(in: self).x - bounds.midX
        if abs(x) < step / 2 { onOpen?() }
        else { move(x > 0 ? 1 : -1) }
    }

    func move(_ direction: Int) {
        guard !posters.isEmpty else { return }
        onSelect?((selected + direction + posters.count) % posters.count)
    }

    override func accessibilityIncrement() { move(1) }
    override func accessibilityDecrement() { move(-1) }
    override func accessibilityActivate() -> Bool {
        onOpen?()
        return true
    }
}
