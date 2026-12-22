import UIKit

@MainActor
final class AppCoordinator {
    private let window: UIWindow
    private let model: MusicViewModel
    private let player: AudioPlayerService
    private let nowPlaying: NowPlayingService
    private let importer = TrackImporter()
    private let tabs: UITabBarController = {
        let controller = UITabBarController()
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = Palette.surface
        controller.tabBar.standardAppearance = appearance
        controller.tabBar.scrollEdgeAppearance = appearance
        return controller
    }()

    private lazy var home = HomeViewController(model: model, coordinator: self, player: player)
    private lazy var search = SearchViewController(model: model, coordinator: self)
    private lazy var miniPlayer = MiniPlayerController(tabs: tabs, player: player)

    init(window: UIWindow, model: MusicViewModel, player: AudioPlayerService) {
        self.window = window
        self.model = model
        self.player = player
        nowPlaying = NowPlayingService(player: player)
    }

    func setActive(_ active: Bool) { model.setActive(active) }

    // MARK: - Запуск приложения

    func start() {
        setupTabs()
        showIntro()
        miniPlayer.onOpen = { [weak self] in self?.showPlayer() }
        miniPlayer.attach()
        model.onError = { [weak self] error in self?.showError(error) }
        Task { await model.start() }
    }

    private func setupTabs() {
        let library = LibraryViewController(model: model, coordinator: self)
        let profile = ProfileViewController(model: model, coordinator: self)
        tabs.viewControllers = [
            navigation(home, title: String(localized: "Home"), image: "house"),
            navigation(search, title: String(localized: "Search"), image: "magnifyingglass"),
            navigation(library, title: String(localized: "Library"), image: "square.stack"),
            navigation(profile, title: String(localized: "Profile"), image: "person.crop.circle")
        ]
    }

    private func showIntro() {
        window.tintColor = Palette.accent
        let onboarding = OnboardingViewController()
        onboarding.onFinish = { [weak self] genre in
            guard let self else { return }
            self.home.configureWave(for: genre)
            UIView.transition(with: self.window, duration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.45,
                              options: .transitionCrossDissolve) {
                self.window.rootViewController = self.tabs
            }
        }
        window.rootViewController = onboarding
        window.overrideUserInterfaceStyle = .dark
        window.makeKeyAndVisible()
    }

    private func navigation(_ viewController: UIViewController, title: String, image: String) -> UINavigationController {
        let navigation = UINavigationController(rootViewController: viewController)
        navigation.navigationBar.prefersLargeTitles = true
        navigation.tabBarItem = UITabBarItem(title: title, image: UIImage(systemName: image), tag: 0)
        return navigation
    }

    private var presenter: UIViewController {
        var visible = (tabs.selectedViewController as? UINavigationController)?.visibleViewController ?? tabs
        while let presented = visible.presentedViewController { visible = presented }
        return visible
    }

    // MARK: - Навигация по каталогу

    func openSearch() {
        tabs.selectedIndex = 1
        miniPlayer.updateMiniPlayer()
        search.navigationController?.popToRootViewController(animated: false)
        search.focusSearch()
    }

    func show(_ title: String, tracks: [Track], section: String? = nil) {
        push(DetailViewController(title: title, model: model, coordinator: self) { _ in
            [MusicSection(title: section, rows: tracks.map(MusicRow.track))]
        })
    }

    func showGenre(_ genre: String) {
        push(DetailViewController(title: genre, model: model, coordinator: self) { model in
            DetailSections.genre(genre, catalog: model.catalog)
        })
    }

    func showArtist(_ artist: Artist) {
        push(DetailViewController(title: artist.name, model: model, coordinator: self) { [weak self] model in
            DetailSections.artist(artist, catalog: model.catalog) { album in self?.showAlbum(album) }
        })
    }

    func showAlbum(_ album: Album) {
        push(DetailViewController(title: album.title, model: model, coordinator: self) { [weak self] model in
            DetailSections.album(album, catalog: model.catalog) { artist in self?.showArtist(artist) }
        })
    }

    func showPlaylist(_ playlist: Playlist, editable: Bool, chooseTracks: Bool = false) {
        let detail = DetailViewController(title: playlist.displayTitle, model: model, coordinator: self) { [weak self] model in
            DetailSections.playlist(playlist, editable: editable, catalog: model.catalog,
                                    playlists: model.library.playlists) { item in self?.showTrackPicker(for: item) }
        }
        if editable {
            detail.extraTrackAction = { [weak self] track in
                UIAction(title: String(localized: "Remove from playlist"), image: UIImage(systemName: "minus.circle")) { _ in
                    self?.model.library.remove(track, from: playlist)
                }
            }
        }
        if chooseTracks, let navigation = tabs.selectedViewController as? UINavigationController {
            navigation.pushViewController(detail, animated: false)
            showTrackPicker(for: playlist)
        } else {
            push(detail)
        }
    }

    private func showTrackPicker(for playlist: Playlist) {
        push(TrackPickerViewController(playlist: playlist, model: model, coordinator: self))
    }

    private func push(_ viewController: UIViewController) {
        (tabs.selectedViewController as? UINavigationController)?.pushViewController(viewController, animated: true)
    }

    // MARK: - Воспроизведение

    func playWave(_ tracks: [Track]) {
        let playable = tracks.filter(model.canPlay)
        guard let first = tracks.first else { return }
        guard model.canPlay(first) else {
            play(first, in: tracks)
            return
        }
        player.play(first, in: playable)
    }

    func play(_ track: Track, in queue: [Track]) {
        guard model.canPlay(track) else {
            importer.chooseFile(for: track, from: presenter) { [weak self] url in
                self?.importTrack(url, for: track, queue: queue)
            }
            return
        }
        player.play(track, in: queue.filter(model.canPlay))
        showPlayer()
    }

    private func importTrack(_ url: URL, for track: Track, queue: [Track]) {
        Task {
            do {
                try await model.downloads.importMP3(url, for: track)
                let updated = model.catalog.tracks(for: queue.map(\.id))
                guard let current = model.catalog.tracks.first(where: { item in item.id == track.id }),
                      model.canPlay(current) else { return }
                play(current, in: updated)
            } catch {
                showMessage(String(localized: "Couldn’t add MP3"), error.localizedDescription)
            }
        }
    }

    func showPlayer() {
        guard player.current != nil, !(presenter is PlayerViewController) else { return }
        let controller = PlayerViewController(model: model, player: player)
        controller.modalPresentationStyle = .fullScreen
        controller.transitioningDelegate = controller
        presenter.present(controller, animated: true)
    }

    func showAuth() {
        let auth = AuthViewController(model: model)
        presenter.present(UINavigationController(rootViewController: auth), animated: true)
    }

    // MARK: - Плейлисты

    func addToPlaylist(_ track: Track) {
        let alert = UIAlertController(title: String(localized: "Add to playlist"), message: nil, preferredStyle: .alert)
        for playlist in model.library.playlists {
            alert.addAction(UIAlertAction(title: playlist.title, style: .default) { [weak self] _ in
                self?.model.addTracks([track.id], to: playlist)
            })
        }
        alert.addTextField { field in field.placeholder = String(localized: "New playlist name") }
        alert.addAction(UIAlertAction(title: String(localized: "Create and add"), style: .default) { [weak self, weak alert] _ in
            self?.savePlaylist(named: alert?.textFields?.first?.text, including: track)
        })
        alert.addAction(UIAlertAction(title: String(localized: "Cancel"), style: .cancel))
        presenter.present(alert, animated: true)
    }

    func createPlaylist() {
        let alert = UIAlertController(title: String(localized: "New playlist"), message: nil, preferredStyle: .alert)
        alert.addTextField { field in field.placeholder = String(localized: "Name") }
        alert.addAction(UIAlertAction(title: String(localized: "Cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: String(localized: "Create"), style: .default) { [weak self, weak alert] _ in
            self?.savePlaylist(named: alert?.textFields?.first?.text, including: nil)
        })
        presenter.present(alert, animated: true)
    }

    private func savePlaylist(named title: String?, including track: Track?) {
        guard let title, let playlist = model.library.createPlaylist(title, including: track) else { return }
        if track == nil { showPlaylist(playlist, editable: true, chooseTracks: true) }
    }

    func deletePlaylist(_ playlist: Playlist) {
        let alert = UIAlertController(title: String(localized: "Delete playlist?"), message: playlist.title, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: String(localized: "Cancel"), style: .cancel))
        alert.addAction(UIAlertAction(title: String(localized: "Delete"), style: .destructive) { [weak self] _ in
            self?.model.library.deletePlaylist(playlist)
        })
        presenter.present(alert, animated: true)
    }

    // MARK: - Сообщения

    func showMessage(_ title: String, _ message: String?) {
        guard !(presenter is UIAlertController) else { return }
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: String(localized: "OK"), style: .default))
        presenter.present(alert, animated: true)
    }

    func showError(_ error: Error) { showMessage(String(localized: "Check your connection or settings"), error.localizedDescription) }
}
