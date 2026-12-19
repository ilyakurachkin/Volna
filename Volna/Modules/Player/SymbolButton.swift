import UIKit

func symbolButton(_ symbol: String, label: String, size: CGFloat = 23) -> UIButton {
    let button = UIButton(type: .system)
    button.setPreferredSymbolConfiguration(.init(pointSize: size, weight: .semibold), forImageIn: .normal)
    button.setImage(UIImage(systemName: symbol), for: .normal)
    button.accessibilityLabel = label
    return button
}
