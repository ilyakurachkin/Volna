import UIKit

final class MusicTextCell: UITableViewCell {
    func configure(title: String, detail: String? = nil, icon: String? = nil, isAction: Bool = false) {
        selectionStyle = isAction ? .default : .none
        var content = isAction ? UIListContentConfiguration.subtitleCell() : .cell()
        content.text = title
        content.secondaryText = detail
        content.secondaryTextProperties.color = .secondaryLabel
        if let icon {
            content.image = UIImage(systemName: icon)
            content.imageProperties.tintColor = Palette.accent
            content.imageProperties.reservedLayoutSize = CGSize(width: 30, height: 30)
        }
        if !isAction {
            content.textProperties.color = .secondaryLabel
            content.textProperties.numberOfLines = 0
        }
        contentConfiguration = content
        backgroundColor = Palette.surface
        accessoryType = isAction ? .disclosureIndicator : .none
    }

}
