import UIKit
import Combine
import SnapKit

@MainActor
final class MiniPlayerController: NSObject, UITabBarControllerDelegate {
    private let tabs: UITabBarController
    private let player: MiniPlayerControls
    private let miniPlayer: MiniPlayerView = { MiniPlayerView() }()
    private var subscriptions = Set<AnyCancellable>()
    var onOpen: (() -> Void)?

    init(tabs: UITabBarController, player: MiniPlayerControls) {
        self.tabs = tabs
        self.player = player
        super.init()
    }

    func attach() {
        tabs.delegate = self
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

    func tabBarController(_ tabBarController: UITabBarController, didSelect viewController: UIViewController) {
        updateMiniPlayer()
    }

    func updateMiniPlayer() {
        let visible = tabs.selectedIndex != 0 && player.current != nil
        miniPlayer.isHidden = !visible
        miniPlayer.update(track: player.current, playing: player.isPlaying)
        miniPlayer.displayProgress(player.elapsed, duration: player.duration)
        if #available(iOS 26.0, *) {
            if visible, tabs.bottomAccessory == nil {
                tabs.bottomAccessory = UITabAccessory(contentView: miniPlayer)
            } else if !visible, tabs.bottomAccessory != nil {
                tabs.bottomAccessory = nil
            }
        } else {
            tabs.view.bringSubviewToFront(miniPlayer)
            for (index, navigation) in (tabs.viewControllers ?? []).enumerated() {
                navigation.additionalSafeAreaInsets.bottom = index != 0 && player.current != nil ? 70 : 0
            }
        }
    }
}
