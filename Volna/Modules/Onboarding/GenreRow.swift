import UIKit
import SnapKit

final class GenreRow: UIControl {
    let genre: Genre

    private let separator: UIView = {
        let view = UIView()
        view.backgroundColor = UIColor(white: 0.18, alpha: 1)
        return view
    }()
    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = UIFontMetrics(forTextStyle: .title2).scaledFont(for: .systemFont(ofSize: 22, weight: .bold))
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }()
    private let icon: UIImageView = {
        let view = UIImageView()
        view.contentMode = .center
        return view
    }()
    private let wave: GenreWaveView = { GenreWaveView(style: .bars) }()

    init(genre: Genre) {
        self.genre = genre
        super.init(frame: .zero)
        nameLabel.text = genre.title
        isAccessibilityElement = true
        accessibilityLabel = genre.title
        setupLayout()
        updateSelection()
    }

    required init?(coder: NSCoder) { nil }

    override var isSelected: Bool {
        didSet {
            if oldValue != isSelected { updateSelection() }
        }
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.65 : 1 }
    }

    private func updateSelection() {
        let symbol = isSelected ? "checkmark.circle.fill" : "plus"
        let config = UIImage.SymbolConfiguration(pointSize: isSelected ? 24 : 18, weight: .medium)
        icon.image = UIImage(systemName: symbol, withConfiguration: config)
        icon.tintColor = isSelected ? OnboardingView.lime : .lightGray
        nameLabel.textColor = isSelected ? OnboardingView.lime : .white
        wave.isHidden = !isSelected
        accessibilityTraits = isSelected ? [.button, .selected] : .button
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Крупному тексту отдаём место декоративной волны.
        wave.isHidden = !isSelected || wave.bounds.width < 40
    }

    private func setupLayout() {
        for view in [separator, nameLabel, icon, wave] {
            view.isUserInteractionEnabled = false
            addSubview(view)
        }
        snp.makeConstraints { make in make.height.greaterThanOrEqualTo(48) }
        separator.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.height.equalTo(0.6)
        }
        icon.snp.makeConstraints { make in
            make.centerY.equalToSuperview()
            make.trailing.equalToSuperview()
            make.size.equalTo(38)
        }
        nameLabel.snp.makeConstraints { make in
            make.centerY.leading.equalToSuperview()
            make.top.greaterThanOrEqualToSuperview().offset(7)
        }
        wave.snp.makeConstraints { make in
            make.centerY.equalToSuperview()
            make.height.equalTo(28)
            make.leading.greaterThanOrEqualTo(nameLabel.snp.trailing).offset(6)
            make.trailing.equalTo(icon.snp.leading).offset(-10)
            make.width.greaterThanOrEqualTo(0)
            make.width.equalTo(100).priority(700)
        }
    }
}
