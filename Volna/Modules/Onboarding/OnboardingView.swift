import UIKit
import SnapKit

final class OnboardingView: UIView {
    static let lime = UIColor(red: 0.79, green: 0.98, blue: 0.02, alpha: 1)
    var onSelect: ((Genre) -> Void)?
    var onTune: (() -> Void)?

    private let scroll: UIScrollView = {
        let view = UIScrollView()
        view.contentInsetAdjustmentBehavior = .never
        view.delaysContentTouches = false
        return view
    }()
    private let content: UIView = { UIView() }()
    private let waves: GenreWaveView = { GenreWaveView(style: .header) }()
    private let logo: UIImageView = {
        let view = UIImageView(image: UIImage(named: "Wordmark"))
        view.contentMode = .scaleAspectFit
        return view
    }()
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = String(localized: "What do you listen to?")
        label.font = UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: .systemFont(ofSize: 37, weight: .heavy))
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .white
        label.numberOfLines = 0
        label.accessibilityTraits = .header
        return label
    }()
    private let hintLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .callout)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = UIColor(white: 0.74, alpha: 1)
        label.text = String(localized: "Choose one or more genres.")
        label.numberOfLines = 0
        return label
    }()
    private let rows: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.distribution = .fillEqually
        return stack
    }()
    private let tune: UIButton = {
        let button = UIButton(type: .custom)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.75
        button.layer.cornerRadius = 18
        return button
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(white: 0.035, alpha: 1)
        setupLayout()
        setupActions()
        display([])
    }

    required init?(coder: NSCoder) { nil }

    // MARK: - Выбор жанров

    private func setupActions() {
        for genre in Genre.allCases {
            let row = GenreRow(genre: genre)
            row.addAction(UIAction { [weak self] _ in self?.onSelect?(genre) }, for: .touchUpInside)
            rows.addArrangedSubview(row)
        }
        tune.addAction(UIAction { [weak self] _ in self?.onTune?() }, for: .touchUpInside)
    }

    func display(_ genres: [Genre]) {
        for case let row as GenreRow in rows.arrangedSubviews {
            row.isSelected = genres.contains(row.genre)
        }
        let title = String(localized: "Tune my wave").uppercased()
        let font = UIFont(name: "VolnaRiff", size: 32) ?? .boldSystemFont(ofSize: 22)
        let text = NSAttributedString(string: title, attributes: [
            .font: font,
            .foregroundColor: genres.isEmpty ? UIColor.white : UIColor.black
        ])
        tune.setAttributedTitle(text, for: .normal)
        tune.isEnabled = !genres.isEmpty
        tune.backgroundColor = tune.isEnabled ? Self.lime : .darkGray
    }

    // MARK: - Вёрстка

    private func setupLayout() {
        addSubview(scroll)
        addSubview(tune)
        scroll.addSubview(content)
        for view in [waves, logo, titleLabel, hintLabel, rows] {
            content.addSubview(view)
        }
        let safe = safeAreaLayoutGuide
        tune.snp.makeConstraints { make in
            make.centerX.equalTo(safe)
            make.width.equalTo(safe).offset(-38).priority(999)
            make.width.lessThanOrEqualTo(540)
            make.height.equalTo(60)
            make.bottom.equalTo(safe).inset(18)
        }
        scroll.snp.makeConstraints { make in
            make.top.leading.trailing.equalTo(safe)
            make.bottom.equalTo(tune.snp.top).offset(-10)
        }
        content.snp.makeConstraints { make in
            make.edges.equalTo(scroll.contentLayoutGuide)
            make.width.equalTo(scroll.frameLayoutGuide)
            make.height.lessThanOrEqualTo(scroll.frameLayoutGuide).priority(751)
        }
        logo.snp.makeConstraints { make in
            make.leading.equalTo(tune).offset(1)
            make.top.equalToSuperview().offset(10)
            make.width.equalTo(128)
            make.height.equalTo(65)
        }
        waves.snp.makeConstraints { make in
            make.leading.trailing.top.equalToSuperview()
            make.height.equalTo(100)
        }
        titleLabel.snp.makeConstraints { make in
            make.leading.trailing.equalTo(tune).inset(2)
            make.top.equalTo(logo.snp.bottom).offset(22)
        }
        hintLabel.snp.makeConstraints { make in
            make.leading.trailing.equalTo(titleLabel)
            make.top.equalTo(titleLabel.snp.bottom).offset(6)
        }
        rows.snp.makeConstraints { make in
            make.leading.trailing.equalTo(titleLabel)
            make.top.equalTo(hintLabel.snp.bottom).offset(20)
            make.bottom.equalToSuperview().inset(10)
            make.height.equalTo(56 * Genre.allCases.count).priority(749)
        }
    }
}
