import UIKit

@MainActor
enum AppDependencies {
    static func makeCoordinator(window: UIWindow) -> AppCoordinator {
        let project = FirestoreService.projectID
        let config = loadConfig(for: project)
        let session = loadSession(for: config)
        var auth: AuthService?
        if let config {
            auth = AuthService(config: config, session: session)
        }

        let cloud = FirestoreService(project: project)
        let store = LocalStore()
        let library = LibraryManager(cache: store, cloud: cloud, tokens: auth)
        let downloads = DownloadManager(files: store)
        let model = MusicViewModel(source: cloud, cache: store, catalogKey: "firestore-" + project,
                                   auth: auth, session: session, library: library, downloads: downloads)
        let player = AudioPlayerService()
        connectPlayer(player, to: model)
        return AppCoordinator(window: window, model: model, player: player)
    }

    private static func loadConfig(for project: String) -> FirebaseConfig? {
        guard let config = FirebaseConfig.load(), config.projectID == project else { return nil }
        return config
    }

    private static func loadSession(for config: FirebaseConfig?) -> AuthSession? {
        guard let session = SessionVault.read(), session.projectID == config?.projectID else { return nil }
        return session
    }

    private static func connectPlayer(_ player: AudioPlayerService, to model: MusicViewModel) {
        let library = model.library
        let downloads = model.downloads
        player.source = { [weak model] track in
            guard let model else { return nil }
            return await model.downloads.source(for: track, quality: model.library.quality)
        }
        player.onPlay = { [weak library] track in library?.record(track) }
        player.onError = { [weak model] error in model?.onError?(error) }
        model.onAccountChange = { [weak player] in player?.stop() }
        downloads.onFileChange = { [weak player] id in player?.refreshPreload(for: id) }
        library.onQualityChange = { [weak player] in player?.refreshPreload() }
    }
}
