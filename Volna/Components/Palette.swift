import UIKit

enum Palette {
    static let accent = UIColor(red: 0.88, green: 1, blue: 0.04, alpha: 1)
    static let background = UIColor(white: 0.025, alpha: 1)
    static let surface = UIColor(white: 0.085, alpha: 1)

    static func displayFont(_ style: UIFont.TextStyle, size: CGFloat) -> UIFont {
        let font = UIFont.systemFont(ofSize: size, weight: .black)
        let descriptor = font.fontDescriptor.withDesign(.monospaced) ?? font.fontDescriptor
        return UIFontMetrics(forTextStyle: style).scaledFont(for: UIFont(descriptor: descriptor, size: size))
    }

    static func color(_ hex: String) -> UIColor {
        guard let value = Int(hex, radix: 16) else { return accent }
        return UIColor(red: CGFloat(value >> 16 & 255) / 255, green: CGFloat(value >> 8 & 255) / 255,
                       blue: CGFloat(value & 255) / 255, alpha: 1)
    }
}
