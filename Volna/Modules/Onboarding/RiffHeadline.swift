import UIKit

final class RiffHeadline: UILabel {
    override func drawText(in rect: CGRect) {
        let lineHeight = font.lineHeight
        let image = UIGraphicsImageRenderer(size: CGSize(width: 1, height: lineHeight)).image { renderer in
            let shades: [CGFloat] = [0.48, 1, 0.72, 0.36, 0.92, 1]
            let colors = shades.map { shade in UIColor(white: shade, alpha: 1).cgColor }
            let stops: [CGFloat] = [0, 0.27, 0.54, 0.56, 0.8, 1]
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                            colors: colors as CFArray, locations: stops) else { return }
            renderer.cgContext.drawLinearGradient(gradient, start: .zero,
                                                  end: CGPoint(x: 0, y: lineHeight), options: [])
        }
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font as Any,
            .foregroundColor: UIColor(patternImage: image)
        ]
        (text ?? "").draw(in: rect, withAttributes: attributes)
    }
}
