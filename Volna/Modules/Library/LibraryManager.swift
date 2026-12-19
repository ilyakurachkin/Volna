import Foundation

@MainActor
final class LibraryManager {
    private let cache: DataCache
    private let cloud: LibraryCloud
    private let tokens: TokenProvider?
    private var session: AuthSession?
    private var owner = "demo"
    private var accountVersion = UUID()
    private var revision = 0
    private var persistTask: Task<Void, Never>?
    private var syncTask: Task<Void, Never>?
    private var library = LibraryState()

    var onChange: (() -> Void)?
    var onError: ((Error) -> Void)?
    var onSyncFailure: (() -> Void)?
    var onQualityChange: (() -> Void)?
    var playlists: [Playlist] { library.playlists }
    var favorites: [String] { library.favorites }
    var history: [String] { library.history }
    var quality: AudioQuality { library.quality }

    init(cache: DataCache, cloud: LibraryCloud, tokens: TokenProvider?) {
        self.cache = cache
        self.cloud = cloud
        self.tokens = tokens
    }

    // MARK: - Восстановление медиатеки

    func load(session: AuthSession?, owner: String) async {
        let version = UUID()
        accountVersion = version
        syncTask?.cancel()
        syncTask = nil
        self.session = session
        self.owner = owner
        library = LibraryState()
        await persistTask?.value
        guard version == accountVersion else { return }
        let saved = try? await cache.load(LibraryState.self, key: "library-" + owner)
        guard version == accountVersion else { return }
        library = saved ?? LibraryState()
    }

    func refresh() async throws {
        guard let session, let tokens else { return }
        let version = accountVersion
        let token = try await tokens.token(owner: session.uid)
        guard version == accountVersion else { return }
        let (favorites, playlists, needsSetup) = try await cloud.library(owner: session.uid, token: token)
        guard version == accountVersion else { return }
        if needsSetup { library.needsSync = true }
        if library.applyCloudData(favorites: favorites, playlists: playlists, isSaving: syncTask != nil) {
            enqueuePersistence()
        }
        onChange?()
        syncLibrary()
    }

    // MARK: - История и избранное

    func record(_ track: Track) {
        updateLibrary { state in
            state.record(track.id)
        }
    }

    func isFavorite(_ track: Track) -> Bool { library.favorites.contains(track.id) }

    func toggleFavorite(_ track: Track) {
        updateLibrary(sync: true) { state in
            state.toggleFavorite(track.id)
        }
    }

    // MARK: - Плейлисты

    func createPlaylist(_ name: String, including track: Track? = nil) -> Playlist? {
        let name = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
        guard !name.isEmpty else { return nil }
        var trackIDs: [String] = []
        if let track { trackIDs.append(track.id) }

        let playlist = Playlist(id: UUID().uuidString, title: name, description: "", trackIDs: trackIDs)
        updateLibrary(sync: true) { state in
            state.playlists.append(playlist)
        }
        return playlist
    }

    func availableTracks(for playlist: Playlist, query: String, catalog: Catalog) -> [Track] {
        guard let current = library.playlists.first(where: { item in item.id == playlist.id }) else { return [] }
        let existing = Set(current.trackIDs)
        var tracks = catalog.tracks
        if !query.isEmpty { tracks = catalog.search(query) }
        return tracks.filter { track in !existing.contains(track.id) }
    }

    func addTracks(_ ids: [String], to playlist: Playlist, catalog: Catalog) {
        guard let index = library.playlists.firstIndex(where: { item in item.id == playlist.id }) else { return }
        let available = availableTracks(for: playlist, query: "", catalog: catalog)
        var availableIDs = Set(available.map(\.id))
        var additions: [String] = []
        // Сохраняем порядок выбора. Каждый ID можно добавить только один раз.
        for id in ids {
            if availableIDs.remove(id) != nil { additions.append(id) }
        }
        guard !additions.isEmpty else { return }
        updateLibrary(sync: true) { state in
            state.playlists[index].trackIDs.append(contentsOf: additions)
        }
    }

    func remove(_ track: Track, from playlist: Playlist) {
        guard let index = library.playlists.firstIndex(where: { item in item.id == playlist.id }) else { return }
        updateLibrary(sync: true) { state in
            state.playlists[index].trackIDs.removeAll { id in id == track.id }
        }
    }

    func deletePlaylist(_ playlist: Playlist) {
        updateLibrary(sync: true) { state in
            state.playlists.removeAll { item in item.id == playlist.id }
        }
    }

    // MARK: - Настройки

    func setQuality(_ quality: AudioQuality) {
        guard quality != library.quality else { return }
        updateLibrary { state in
            state.quality = quality
        }
        onQualityChange?()
    }

    // MARK: - Сохранение медиатеки на устройстве и в Firestore

    private func updateLibrary(sync: Bool = false, change: (inout LibraryState) -> Void) {
        change(&library)
        if sync, session != nil {
            revision += 1
            library.needsSync = true
        }
        enqueuePersistence()
        onChange?()
        if sync { syncLibrary() }
    }

    private func enqueuePersistence() {
        let snapshot = library
        let key = "library-" + owner
        // Записи выполняются по очереди, чтобы старый снимок не заменил новый.
        let previous = persistTask
        let accountVersion = self.accountVersion
        persistTask = Task { [weak self, cache] in
            await previous?.value
            do { try await cache.save(snapshot, key: key) }
            catch { if self?.accountVersion == accountVersion { self?.onError?(error) } }
        }
    }

    private func syncLibrary() {
        guard let session, let tokens,
              library.cloudLoaded == true, library.needsSync, syncTask == nil else { return }
        let accountVersion = self.accountVersion
        syncTask = Task { [weak self] in
            guard let self else { return }
            defer { if accountVersion == self.accountVersion { syncTask = nil } }
            while library.needsSync && accountVersion == self.accountVersion && !Task.isCancelled {
                let revision = self.revision
                let snapshot = library
                do {
                    let token = try await tokens.token(owner: session.uid)
                    try Task.checkCancellation()
                    try await cloud.saveLibrary(snapshot, session: session, token: token)
                    guard accountVersion == self.accountVersion else { return }
                    // Во время запроса пользователь мог снова изменить плейлист.
                    if revision == self.revision {
                        library.needsSync = false
                        enqueuePersistence()
                        onChange?()
                    }
                } catch {
                    guard accountVersion == self.accountVersion else { return }
                    onSyncFailure?()
                    onChange?()
                    return
                }
            }
        }
    }
}
