import UIKit

final class ArtworkView: UIImageView {

    private var artworkTask: Task<Void, Never>?

    init(cornerRadius: CGFloat = 9) {
        super.init(frame: .zero)
        layer.cornerRadius = cornerRadius
        clipsToBounds = true
        contentMode = .scaleAspectFill
        tintColor = .white
        isAccessibilityElement = false
    }

    required init?(coder: NSCoder) { nil }

    deinit { artworkTask?.cancel() }

    func display(_ track: Track?) {
        artworkTask?.cancel()
        image = UIImage(systemName: "music.note")?.withRenderingMode(.alwaysTemplate)
        contentMode = .center
        guard let track else {
            backgroundColor = Palette.accent
            return
        }
        backgroundColor = Palette.color(track.color)
        artworkTask = Task { [weak self] in
            guard let image = await ArtworkLoader.image(for: track), !Task.isCancelled else { return }
            self?.setCover(image)
        }
    }

    private func setCover(_ image: UIImage) {
        self.image = image
        contentMode = .scaleAspectFill
    }
}
