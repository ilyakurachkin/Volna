import Combine
import Foundation

@MainActor
protocol SignInModel {
    var cloudEnabled: Bool { get }
    func signIn(email: String, password: String, register: Bool) async throws
}

@MainActor
protocol FavoriteTracks {
    var changes: PassthroughSubject<Void, Never> { get }
    func isFavorite(_ track: Track) -> Bool
    func toggleFavorite(_ track: Track)
}

@MainActor
final class MusicViewModel: SignInModel, FavoriteTracks {
    let changes = PassthroughSubject<Void, Never>()
    let library: LibraryManager
    let downloads: DownloadManager
    var onError: ((Error) -> Void)?
    var onAccountChange: (() -> Void)?

    private let source: CatalogSource
    private let cache: DataCache
    private let catalogKey: String
    private let auth: AccountService?
    private var session: AuthSession?
    private var ready = false
    private var accountAction = false
    private var accountVersion = UUID()
    private var refreshTask: Task<Void, Never>?
    private var polling: Task<Void, Never>?

    private(set) var catalog = Catalog.empty
    private(set) var status = ""
    var cloudEnabled: Bool { auth != nil }
    var email: String? { session?.email }
    var isGuest: Bool { session == nil }
    var recent: [Track] { catalog.tracks(for: library.history) }
    var favorites: [Track] { catalog.tracks(for: library.favorites) }
    var offline: [Track] { catalog.tracks.filter { track in downloads.offlineIDs.contains(track.id) } }

    init(source: CatalogSource, cache: DataCache, catalogKey: String,
         auth: AccountService?, session: AuthSession?, library: LibraryManager, downloads: DownloadManager) {
        self.source = source
        self.cache = cache
        self.catalogKey = catalogKey
        self.auth = auth
        self.session = session
        self.library = library
        self.downloads = downloads
        library.onChange = { [weak self] in self?.changes.send() }
        library.onError = { [weak self] error in self?.onError?(error) }
        library.onSyncFailure = { [weak self] in
            self?.status = String(localized: "Changes saved on this device")
        }
        downloads.onChange = { [weak self] in self?.updateCovers() }
    }

    deinit { polling?.cancel() }

    // MARK: - Загрузка каталога

    func setActive(_ active: Bool) {
        polling?.cancel()
        guard active else { return }
        polling = Task { [weak self] in
            while !Task.isCancelled {
                self?.refresh()
                try? await Task.sleep(nanoseconds: 90_000_000_000)
            }
        }
    }

    func start() async {
        let version = accountVersion
        var owner = "demo"
        if let session {
            owner = "\(session.projectID)-\(session.uid)"
        }
        downloads.reset(owner: owner)
        await library.load(session: session, owner: owner)
        guard version == accountVersion else { return }
        let cached = try? await cache.load(Catalog.self, key: catalogKey)
        guard version == accountVersion else { return }
        catalog = cached ?? .empty
        status = String(localized: "Syncing with Firebase…")
        changes.send()
        await downloads.scan(catalog.tracks)
        guard version == accountVersion else { return }
        ready = true
        refresh()
    }

    private func updateCovers() {
        for index in catalog.tracks.indices {
            let id = catalog.tracks[index].id
            catalog.tracks[index].localCover = downloads.covers[id]
        }
        changes.send()
    }

    func refresh() {
        guard ready, refreshTask == nil else { return }
        let version = accountVersion
        refreshTask = Task { [weak self] in
            guard let self else { return }
            defer { if version == accountVersion { refreshTask = nil } }
            await refreshCatalog(version: version)
        }
    }

    private func refreshCatalog(version: UUID) async {
        // После каждого ожидания проверяем, что аккаунт остался прежним.
        do {
            let latest = try await source.catalog()
            guard version == accountVersion else { return }
            catalog = latest
            status = ""
            if latest.tracks.isEmpty {
                status = String(localized: "No tracks in the catalog yet")
            }
            updateCovers()
            await downloads.scan(latest.tracks)
            guard version == accountVersion else { return }
            try? await cache.save(latest, key: catalogKey)
            guard version == accountVersion else { return }
            try await library.refresh()
        } catch {
            guard version == accountVersion else { return }
            if catalog.tracks.isEmpty {
                status = String(localized: "Couldn’t load the Firebase catalog")
            } else {
                status = String(localized: "Offline • saved library")
            }
            changes.send()
        }
    }

    // MARK: - Вход и выход

    func signIn(email: String, password: String, register: Bool) async throws {
        guard let auth else { throw DataError.configuration }
        guard !accountAction else { throw CancellationError() }
        accountAction = true
        defer { accountAction = false }
        let session = try await auth.signIn(email: email, password: password, register: register)
        await changeAccount(to: session)
    }

    func signOut() async throws {
        guard !accountAction else { return }
        accountAction = true
        defer { accountAction = false }
        try await auth?.signOut()
        await changeAccount(to: nil)
    }

    private func changeAccount(to session: AuthSession?) async {
        ready = false
        accountVersion = UUID()
        refreshTask?.cancel()
        refreshTask = nil
        catalog = .empty
        self.session = session
        onAccountChange?()
        await start()
    }

    func isFavorite(_ track: Track) -> Bool { library.isFavorite(track) }
    func toggleFavorite(_ track: Track) { library.toggleFavorite(track) }

    // MARK: - Действия с треками

    func availableTracks(for playlist: Playlist, query: String) -> [Track] {
        library.availableTracks(for: playlist, query: query, catalog: catalog)
    }

    func addTracks(_ ids: [String], to playlist: Playlist) {
        library.addTracks(ids, to: playlist, catalog: catalog)
    }

    func canPlay(_ track: Track) -> Bool {
        !track.audio.isEmpty || downloads.offlineIDs.contains(track.id)
    }

    func toggleDownload(_ track: Track) async throws {
        try await downloads.toggle(track, quality: library.quality)
    }
}
