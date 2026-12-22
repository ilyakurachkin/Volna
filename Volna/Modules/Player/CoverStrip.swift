import UIKit
import SnapKit

// Обложки соседей подгружаются заранее и остаются на экране при смене трека.
final class CoverStrip: UIView {
    private var previous: ArtworkView = { ArtworkView(cornerRadius: 5) }()
    private var centerCover: ArtworkView = { ArtworkView(cornerRadius: 5) }()
    private var nextCover: ArtworkView = { ArtworkView(cornerRadius: 5) }()
    private var currentID: String?
    private var previousID: String?
    private var nextID: String?
    private var spacing: CGFloat { bounds.width + 44 }
    private var offset: CGFloat = 0
    var hasPrevious: Bool { previousID != nil }
    var hasNext: Bool { nextID != nil }

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        addSubview(previous)
        addSubview(centerCover)
        addSubview(nextCover)
    }

    required init?(coder: NSCoder) { nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        positionCovers()
    }

    private func positionCovers() {
        previous.frame = bounds.offsetBy(dx: offset - spacing, dy: 0)
        centerCover.frame = bounds.offsetBy(dx: offset, dy: 0)
        nextCover.frame = bounds.offsetBy(dx: offset + spacing, dy: 0)
    }

    func drag(_ translation: CGFloat) {
        let atEdge = translation > 0 ? !hasPrevious : !hasNext
        offset = atEdge ? translation * 0.15 : min(spacing, max(-spacing, translation))
        positionCovers()
    }

    func snapBack() {
        offset = 0
        let duration = UIAccessibility.isReduceMotionEnabled ? 0 : 0.23
        UIView.animate(withDuration: duration, delay: 0, options: [.curveEaseOut, .beginFromCurrentState, .allowUserInteraction]) {
            self.positionCovers()
        }
    }

    func show(_ track: Track, queue: [Track], wrap: Bool) {
        var before: Track?
        var after: Track?
        if queue.count > 1, let index = queue.firstIndex(where: { $0.id == track.id }) {
            before = index > 0 ? queue[index - 1] : (wrap ? queue.last : nil)
            after = index + 1 < queue.count ? queue[index + 1] : (wrap ? queue.first : nil)
        }
        let changed = currentID != track.id
        guard changed || previousID != before?.id || nextID != after?.id else { return }
        if changed {
            for cover in [previous, centerCover, nextCover] { cover.layer.removeAllAnimations() }
            if track.id == nextID && (track.id != previousID || offset <= 0) {
                (previous, centerCover, nextCover) = (centerCover, nextCover, previous)
                previousID = currentID
                nextID = nil
                offset += spacing
            } else if track.id == previousID {
                (previous, centerCover, nextCover) = (nextCover, previous, centerCover)
                nextID = currentID
                previousID = nil
                offset -= spacing
            } else {
                offset = 0
                centerCover.display(track)
            }
        }
        previous.isHidden = before == nil
        nextCover.isHidden = after == nil
        if let before, before.id != previousID {
            previous.display(before)
        }
        if let after, after.id != nextID {
            nextCover.display(after)
        }
        currentID = track.id
        previousID = before?.id
        nextID = after?.id
        if changed {
            positionCovers()
            snapBack()
        }
    }
}
