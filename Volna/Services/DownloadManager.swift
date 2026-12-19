import Foundation

@MainActor
final class DownloadManager {
    private let files: AudioFiles
    private var owner = "demo"
    private var accountVersion = UUID()
    private var indexVersion = UUID()
    private var inProgress = Set<String>()
    private(set) var offlineIDs = Set<String>()
    private(set) var covers: [String: URL] = [:]
    var onChange: (() -> Void)?
    var onFileChange: ((String) -> Void)?

    init(files: AudioFiles) { self.files = files }

    func reset(owner: String) {
        self.owner = owner
        accountVersion = UUID()
        indexVersion = UUID()
        offlineIDs.removeAll()
        covers.removeAll()
        inProgress.removeAll()
    }

    // MARK: - Выбор источника звука

    func source(for track: Track, quality: AudioQuality) async -> URL? {
        let version = accountVersion
        let local = await files.downloadedURL(track.id, owner: owner)
        guard version == accountVersion else { return nil }
        return local ?? remoteURL(track, quality: quality)
    }

    private func remoteURL(_ track: Track, quality: AudioQuality) -> URL? {
        guard !track.audio.isEmpty else { return nil }
        var address = track.audio
        if quality == .dataSaver, let lowAudio = track.lowAudio {
            address = lowAudio
        }
        guard let url = URL(string: address), url.scheme == "https" else { return nil }
        return url
    }

    // MARK: - Загрузка и импорт

    func isDownloading(_ track: Track) -> Bool { inProgress.contains(track.id) }

    func toggle(_ track: Track, quality: AudioQuality) async throws {
        guard inProgress.insert(track.id).inserted else { return }
        let version = accountVersion
        defer {
            if version == accountVersion {
                inProgress.remove(track.id)
                onChange?()
            }
        }
        onChange?()
        if offlineIDs.contains(track.id) {
            try await files.removeDownload(track.id, owner: owner)
            guard version == accountVersion else { return }
            offlineIDs.remove(track.id)
            covers[track.id] = nil
        } else {
            guard let url = remoteURL(track, quality: quality) else { throw DataError.media }
            try await files.download(url, id: track.id, owner: owner)
            guard version == accountVersion else { return }
            offlineIDs.insert(track.id)
        }
        onFileChange?(track.id)
    }

    func importMP3(_ url: URL, for track: Track) async throws {
        let version = accountVersion
        try await files.importMP3(url, id: track.id, owner: owner)
        guard version == accountVersion else { throw CancellationError() }
        offlineIDs.insert(track.id)
        if let file = await files.downloadedURL(track.id, owner: owner) {
            guard version == accountVersion else { throw CancellationError() }
            covers[track.id] = coverURL(for: file)
        }
        guard version == accountVersion else { throw CancellationError() }
        onFileChange?(track.id)
        onChange?()
    }

    // MARK: - Проверка сохранённых файлов

    func scan(_ tracks: [Track]) async {
        let version = UUID()
        indexVersion = version
        for track in tracks {
            let file = await files.downloadedURL(track.id, owner: owner)
            guard version == indexVersion else { return }
            if inProgress.contains(track.id) { continue }
            if let file {
                offlineIDs.insert(track.id)
                covers[track.id] = coverURL(for: file)
            } else {
                offlineIDs.remove(track.id)
                covers[track.id] = nil
            }
        }
        onChange?()
    }

    private func coverURL(for file: URL) -> URL? {
        let cover = file.appendingPathExtension("cover")
        return FileManager.default.fileExists(atPath: cover.path) ? cover : nil
    }
}
