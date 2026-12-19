import UIKit
import Combine
import SnapKit

@MainActor
final class MiniPlayerController {
    private let tabs: UITabBarController
    private let player: MiniPlayerControls
    private let miniPlayer: MiniPlayerView = { MiniPlayerView() }()
    private var subscriptions = Set<AnyCancellable>()
    var onOpen: (() -> Void)?

    init(tabs: UITabBarController, player: MiniPlayerControls) {
        self.tabs = tabs
        self.player = player
    }

    func attach() {
        if #unavailable(iOS 26.0) {
            tabs.view.addSubview(miniPlayer)
            miniPlayer.snp.makeConstraints { make in
                make.leading.trailing.equalTo(tabs.view.safeAreaLayoutGuide).inset(12)
                make.bottom.equalTo(tabs.tabBar.snp.top).offset(-6)
                make.height.equalTo(60)
            }
        }
        miniPlayer.onOpen = { [weak self] in self?.onOpen?() }
        miniPlayer.onSkip = { [weak self] in self?.player.next() }
        miniPlayer.onToggle = { [weak self] in self?.player.togglePlayback() }
        player.progress.sink { [weak self] elapsed in
            guard let self else { return }
            self.miniPlayer.displayProgress(elapsed, duration: self.player.duration)
        }.store(in: &subscriptions)
        player.changes.sink { [weak self] in self?.updateMiniPlayer() }.store(in: &subscriptions)
        updateMiniPlayer()
    }

    private func updateMiniPlayer() {
        miniPlayer.isHidden = player.current == nil
        miniPlayer.update(track: player.current, playing: player.isPlaying)
        miniPlayer.displayProgress(player.elapsed, duration: player.duration)
        if #available(iOS 26.0, *) {
            if player.current != nil, tabs.bottomAccessory == nil {
                tabs.bottomAccessory = UITabAccessory(contentView: miniPlayer)
            } else if player.current == nil, tabs.bottomAccessory != nil {
                tabs.bottomAccessory = nil
            }
        } else {
            tabs.view.bringSubviewToFront(miniPlayer)
            for navigation in tabs.viewControllers ?? [] {
                navigation.additionalSafeAreaInsets.bottom = player.current == nil ? 0 : 70
            }
        }
    }
}
