import UIKit

final class WaveSlider: UIControl {
    var rising = false
    var maximumValue: Float = 1
    var value: Float = 0 {
        didSet { if oldValue != value { setNeedsDisplay() } }
    }
    var onPreview: ((Float) -> Void)?
    private(set) var isDragging = false
    private var startValue: Float = 0
    private var waveform = UIBezierPath()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isAccessibilityElement = true
        accessibilityTraits = .adjustable
        isExclusiveTouch = true
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Форма волны зависит только от размера, а не от позиции воспроизведения.
        let path = UIBezierPath()
        let width = max(1, bounds.width - 14)
        for x in stride(from: CGFloat(0), through: width, by: 3) {
            let envelope = rising ? x / width : 0.62 + 0.28 * sin(x * 0.09)
            let height = 2 + 31 * envelope * (0.32 + 0.68 * abs(sin(x * 7.89) * cos(x * 0.22)))
            let bar = CGRect(x: 6 + x, y: bounds.midY - height / 2, width: 2, height: height)
            path.append(UIBezierPath(roundedRect: bar, cornerRadius: 1))
        }
        waveform = path
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        let fraction = CGFloat(value / max(1, maximumValue))
        let x = 7 + max(0, min(1, fraction)) * max(1, bounds.width - 14)
        UIColor.darkGray.setFill()
        waveform.fill()
        context.saveGState()
        context.clip(to: CGRect(x: 0, y: 0, width: x, height: bounds.height))
        Palette.accent.setFill()
        waveform.fill()
        context.restoreGState()
        UIColor.white.setFill()
        context.fill(CGRect(x: x - 1, y: bounds.midY - 16, width: 2, height: 32))
        context.fillEllipse(in: CGRect(x: x - 6, y: bounds.midY - 6, width: 12, height: 12))
    }

    private func move(to touch: UITouch) {
        let fraction = (touch.location(in: self).x - 7) / max(1, bounds.width - 14)
        let position = Float(min(1, max(0, fraction))) * maximumValue
        if rising {
            guard position.rounded() != value else { return }
            value = position.rounded()
            sendActions(for: .valueChanged)
        } else {
            value = position
            onPreview?(value)
        }
    }

    override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        startValue = value
        isDragging = true
        move(to: touch)
        return true
    }

    override func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        move(to: touch)
        return true
    }

    override func endTracking(_ touch: UITouch?, with event: UIEvent?) {
        guard isDragging else { return }
        if let touch { move(to: touch) }
        isDragging = false
        if !rising { sendActions(for: .valueChanged) }
    }

    override func cancelTracking(with event: UIEvent?) {
        guard isDragging else { return }
        isDragging = false
        if !rising {
            value = startValue
            onPreview?(value)
        }
    }

    override func accessibilityIncrement() { adjust(by: rising ? 1 : 10) }
    override func accessibilityDecrement() { adjust(by: rising ? -1 : -10) }

    private func adjust(by delta: Float) {
        guard isEnabled else { return }
        value = min(maximumValue, max(0, value + delta))
        sendActions(for: .valueChanged)
    }
}
