import SnapKit
import UIKit

final class ReleaseCard: UIStackView {
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .boldSystemFont(ofSize: 15)
        return label
    }()

    private let artistLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13)
        label.textColor = .lightGray
        return label
    }()

    private let cover: ArtworkView = {
        ArtworkView(cornerRadius: 4)
    }()

    private let playButton: UIButton = {
        UIButton(type: .custom)
    }()

    var onPlay: (() -> Void)?

    init(track: Track) {
        super.init(frame: .zero)
        cover.display(track)
        titleLabel.text = track.title
        artistLabel.text = track.artist
        playButton.accessibilityLabel = String(localized: "Play ") + track.title
        playButton.addAction(UIAction { [weak self] _ in self?.onPlay?() }, for: .touchUpInside)
        setupLayout()
    }

    private func setupLayout() {
        axis = .vertical
        spacing = 3
        addArrangedSubview(cover)
        addArrangedSubview(titleLabel)
        addArrangedSubview(artistLabel)
        setCustomSpacing(7, after: cover)
        cover.snp.makeConstraints { make in make.height.equalTo(122) }
        addSubview(playButton)
        playButton.snp.makeConstraints { make in make.edges.equalToSuperview() }
    }

    required init(coder: NSCoder) { super.init(coder: coder) }
}
