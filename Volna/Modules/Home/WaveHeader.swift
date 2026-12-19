import SnapKit
import UIKit

final class WaveHeader: UIView {
    private let heading: UILabel = {
        let label = UILabel()
        let lines = NSMutableParagraphStyle()
        lines.maximumLineHeight = 57
        label.attributedText = NSAttributedString(string: String(localized: "MY\nWAVE"), attributes: [.paragraphStyle: lines])
        label.numberOfLines = 2
        if #available(iOS 16, *) {
            label.font = .systemFont(ofSize: 61, weight: .black, width: .compressed)
        } else {
            label.font = .boldSystemFont(ofSize: 42)
        }
        label.textColor = .white
        label.adjustsFontSizeToFitWidth = true
        return label
    }()

    private let photo: UIImageView = {
        let imageView = UIImageView(image: UIImage(named: "MetalHero"))
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        return imageView
    }()

    private let shade: CAGradientLayer = {
        let layer = CAGradientLayer()
        layer.colors = [UIColor.black.withAlphaComponent(0.36).cgColor, UIColor.clear.cgColor, UIColor.black.cgColor]
        layer.locations = [0, 0.48, 1]
        return layer
    }()

    private let slider: WaveSlider = {
        let view = WaveSlider()
        view.rising = true
        view.maximumValue = Float(HomeViewModel.waveGenres.count - 1)
        view.value = 0
        view.accessibilityLabel = String(localized: "Intensity")
        return view
    }()

    private let genres: UIStackView = {
        let stack = UIStackView()
        stack.distribution = .fillEqually
        return stack
    }()

    private let covers: UIStackView = {
        let stack = UIStackView()
        stack.spacing = 12
        return stack
    }()

    private let play: UIButton = {
        let button = UIButton(type: .system)
        button.backgroundColor = Palette.accent
        button.tintColor = .black
        button.layer.cornerRadius = 30
        button.setImage(UIImage(systemName: "play.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 26)), for: .normal)
        button.accessibilityLabel = String(localized: "Play My Wave")
        return button
    }()

    private let logo: UIImageView = {
        let imageView = UIImageView(image: UIImage(named: "Wordmark"))
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let search: UIButton = {
        let button = UIButton(type: .system)
        button.accessibilityLabel = String(localized: "Search library")
        button.setImage(UIImage(systemName: "magnifyingglass"), for: .normal)
        button.tintColor = .white
        button.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        button.layer.cornerRadius = 22
        return button
    }()

    private let releases: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle(String(localized: "New releases"), for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 27, weight: .black)
        button.tintColor = .white
        button.contentHorizontalAlignment = .left
        return button
    }()

    private let arrow: UIImageView = {
        UIImageView(image: UIImage(systemName: "arrow.right"))
    }()

    private let scroll: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsHorizontalScrollIndicator = false
        return scrollView
    }()

    private let emptyLabel: UILabel = {
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.textAlignment = .center
        label.text = String(localized: "Your first tracks will appear here")
        return label
    }()

    private func shortTitle(for genre: Genre) -> String {
        switch genre {
        case .rock, .hardcore: return genre.title
        case .heavy: return String(localized: "Heavy")
        case .doom: return String(localized: "Doom")
        case .thrash: return String(localized: "Thrash")
        case .black: return String(localized: "Black")
        case .death: return String(localized: "Death")
        case .brutal: return String(localized: "Brutal")
        }
    }

    private var selection = 0
    private var tracks: [Track] = []
    var onStyleChange: (([Track]) -> Void)?
    var onPlay: ((Track, [Track]) -> Void)?
    var onSearch: (() -> Void)?
    var onReleases: (() -> Void)?

    // MARK: - Создание и вёрстка

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        overrideUserInterfaceStyle = .dark
        setupLayout()
        setupActions()
        select(selection)
    }

    // MARK: - Действия пользователя

    private func setupActions() {
        search.addAction(UIAction { [weak self] _ in self?.onSearch?() }, for: .touchUpInside)
        play.addAction(UIAction { [weak self] _ in self?.startWave() }, for: .touchUpInside)
        releases.addAction(UIAction { [weak self] _ in self?.onReleases?() }, for: .touchUpInside)
        slider.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.select(Int(self.slider.value.rounded()))
        }, for: .valueChanged)
        for (index, genre) in HomeViewModel.waveGenres.enumerated() {
            let button = makeGenreButton(shortTitle(for: genre))
            button.accessibilityLabel = genre.title
            button.contentVerticalAlignment = index.isMultiple(of: 2) ? .top : .bottom
            button.addAction(UIAction { [weak self] _ in self?.select(index) }, for: .touchUpInside)
            genres.addArrangedSubview(button)
        }
    }

    private func makeGenreButton(_ name: String) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(name, for: .normal)
        button.titleLabel?.font = .boldSystemFont(ofSize: 13)
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.6
        return button
    }

    private func setupLayout() {
        photo.layer.addSublayer(shade)
        releases.addSubview(arrow)
        arrow.snp.makeConstraints { make in make.trailing.centerY.equalToSuperview() }
        scroll.addSubview(covers)
        covers.snp.makeConstraints { make in
            make.edges.equalTo(scroll.contentLayoutGuide).inset(UIEdgeInsets(top: 0, left: 18, bottom: 0, right: 18))
            make.height.equalTo(scroll.frameLayoutGuide)
        }
        for item in [photo, logo, search, heading, play, slider, genres, releases, scroll] { addSubview(item) }
        addSubview(emptyLabel)
        emptyLabel.snp.makeConstraints { make in
            make.centerY.equalTo(scroll)
            make.leading.trailing.equalToSuperview().inset(20)
        }
        photo.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.equalTo(slider.snp.top)
        }
        logo.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(17)
            make.size.equalTo(CGSize(width: 128, height: 64))
            make.centerY.equalTo(search)
        }
        search.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(60)
            make.trailing.equalToSuperview().inset(20)
            make.size.equalTo(44)
        }
        heading.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(20)
            make.bottom.equalTo(photo).inset(5)
            make.trailing.lessThanOrEqualTo(play.snp.leading)
        }
        play.snp.makeConstraints { make in
            make.trailing.bottom.equalTo(photo).inset(20)
            make.size.equalTo(60)
        }
        slider.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(18)
            make.height.equalTo(44)
            make.bottom.equalTo(genres.snp.top).offset(7)
        }
        genres.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(18)
            make.height.equalTo(40)
            make.bottom.equalTo(releases.snp.top).offset(-8)
        }
        releases.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview().inset(18)
            make.height.equalTo(44)
            make.bottom.equalTo(scroll.snp.top).offset(-10)
        }
        scroll.snp.makeConstraints { make in
            make.leading.trailing.bottom.equalToSuperview()
            make.height.equalTo(168)
        }
    }

    required init?(coder: NSCoder) { nil }
    override func layoutSubviews() {
        super.layoutSubviews()
        shade.frame = photo.bounds
    }

    // MARK: - Отображение данных

    func configure(for genre: Genre) {
        guard let index = HomeViewModel.waveGenres.firstIndex(of: genre) else { return }
        select(index, play: false)
    }

    private func select(_ index: Int, play: Bool = true) {
        let changed = selection != index
        selection = index
        slider.value = Float(index)
        slider.accessibilityValue = HomeViewModel.waveGenres[index].title
        for (i, button) in genres.arrangedSubviews.enumerated() {
            button.tintColor = i == index ? Palette.accent : .white
            button.accessibilityTraits = i == index ? [.selected, .button] : .button
        }
        guard play, changed, !tracks.isEmpty else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        onStyleChange?(HomeViewModel.waveQueue(tracks, selection: selection))
    }

    private func startWave() {
        let queue = HomeViewModel.waveQueue(tracks, selection: selection)
        if let first = queue.first { onPlay?(first, queue) }
    }

    func display(_ releases: [Track]) {
        play.accessibilityLabel = String(localized: "Play My Wave")
        let isEmpty = releases.isEmpty
        emptyLabel.isHidden = !isEmpty
        scroll.isHidden = isEmpty
        slider.isEnabled = !isEmpty
        genres.isUserInteractionEnabled = !isEmpty
        play.isEnabled = !isEmpty
        self.releases.isEnabled = !isEmpty
        guard tracks != releases else { return }
        tracks = releases
        for view in covers.arrangedSubviews {
            view.removeFromSuperview()
        }
        for track in releases.prefix(12) {
            let card = ReleaseCard(track: track)
            covers.addArrangedSubview(card)
            card.snp.makeConstraints { make in make.width.equalTo(122) }
            card.onPlay = { [weak self] in
                guard let self else { return }
                self.onPlay?(track, self.tracks)
            }
        }
    }
}
