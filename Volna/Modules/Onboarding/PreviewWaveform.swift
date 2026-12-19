import UIKit

final class PreviewWaveform: UIControl {
    private var bars: [Int] = []
    private var progress = 0.0
    var onSeek: ((Double) -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isAccessibilityElement = true
        accessibilityLabel = String(localized: "Playback position")
        accessibilityTraits = .adjustable
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(seek)))
        addGestureRecognizer(UIPanGestureRecognizer(target: self, action: #selector(seek)))
    }

    required init?(coder: NSCoder) { nil }

    func configure(_ bars: [Int]) {
        self.bars = bars
        display(0)
    }

    func display(_ value: Double) {
        progress = value
        accessibilityValue = String(Int(value * 15)) + " / 15"
        setNeedsDisplay()
    }

    @objc private func seek(_ gesture: UIGestureRecognizer) {
        onSeek?(min(0.999, max(0, gesture.location(in: self).x / max(1, bounds.width))))
    }

    override func accessibilityIncrement() { onSeek?(min(0.999, progress + 0.1)) }
    override func accessibilityDecrement() { onSeek?(max(0, progress - 0.1)) }

    override func draw(_ rect: CGRect) {
        let step = bounds.width / CGFloat(max(1, bars.count))
        for (index, level) in bars.enumerated() {
            let height = CGFloat(level) * bounds.height / 110
            let bar = CGRect(x: CGFloat(index) * step, y: bounds.midY - height / 2, width: step * 0.58, height: height)
            let active = Double(index) < progress * Double(bars.count)
            (active ? StylePickerView.lime : UIColor.lightGray).setFill()
            UIBezierPath(roundedRect: bar, cornerRadius: 2).fill()
        }
    }
}
