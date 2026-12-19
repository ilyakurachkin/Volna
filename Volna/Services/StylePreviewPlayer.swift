import AVFoundation
import UIKit

final class StylePreviewPlayer {
    private let queue = DispatchQueue(label: "volna.previews", qos: .userInitiated)
    private var clips: [String: AVAudioPlayer] = [:]
    private var current: AVAudioPlayer?

    // Одна очередь сохраняет порядок команд даже при быстрых свайпах.
    func prepare(_ keys: [String]) {
        for key in keys {
            queue.async { [weak self] in
                guard let self, self.clips[key] == nil,
                      let data = NSDataAsset(name: "Clip-" + key)?.data,
                      let clip = try? AVAudioPlayer(data: data) else { return }
                clip.numberOfLoops = -1
                clip.volume = 0.6
                clip.prepareToPlay()
                self.clips[key] = clip
            }
        }
    }

    func select(_ key: String, playing: Bool, muted: Bool) {
        queue.async {
            self.current?.pause()
            self.current = self.clips[key]
            self.current?.currentTime = 0
            self.current?.volume = muted ? 0 : 0.6
            if playing { self.current?.play() }
        }
    }

    func setPlaying(_ playing: Bool) {
        queue.async {
            if playing { self.current?.play() } else { self.current?.pause() }
        }
    }

    func setVolume(_ volume: Float, duration: Double = 0) {
        queue.async { self.current?.setVolume(volume, fadeDuration: duration) }
    }

    func seek(_ fraction: Double) {
        queue.async {
            guard let clip = self.current else { return }
            clip.currentTime = clip.duration * fraction
        }
    }

    func readProgress(_ completion: @escaping (Double) -> Void) {
        queue.async {
            guard let clip = self.current, clip.duration > 0 else { return }
            let progress = clip.currentTime / clip.duration
            DispatchQueue.main.async { completion(progress) }
        }
    }

    func stop() {
        queue.async {
            self.current?.stop()
            self.current = nil
            self.clips.removeAll()
        }
    }
}
