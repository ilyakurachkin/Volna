import Foundation
import AVFoundation

actor LocalStore {
    private let folder: URL

    init(folder: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]) {
        self.folder = folder
    }

    func load<T: Decodable & Sendable>(_ type: T.Type, key: String) throws -> T? {
        let file = folder.appendingPathComponent(key + ".json")
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        return try JSONDecoder().decode(type, from: Data(contentsOf: file))
    }

    func save<T: Encodable & Sendable>(_ value: T, key: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent(key + ".json")
        try JSONEncoder().encode(value).write(to: file, options: .atomic)
    }

    private func audioFile(_ id: String, owner: String) -> URL {
        let directory = folder.appendingPathComponent("Audio").appendingPathComponent(owner)
        let fileExtension = id.hasPrefix("mp3-") ? "mp3" : "m4a"
        return directory.appendingPathComponent(id).appendingPathExtension(fileExtension)
    }

    func downloadedURL(_ id: String, owner: String) -> URL? {
        let file = audioFile(id, owner: owner)
        return FileManager.default.fileExists(atPath: file.path) ? file : nil
    }

    func download(_ source: URL, id: String, owner: String) async throws {
        let destination = audioFile(id, owner: owner)
        let data: Data
        if source.isFileURL {
            data = try Data(contentsOf: source)
        } else {
            let (temporary, response) = try await URLSession.shared.download(from: source)
            defer { try? FileManager.default.removeItem(at: temporary) }
            try HTTPClient.validate(response)
            data = try Data(contentsOf: temporary, options: .mappedIfSafe)
        }
        try FileManager.default.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: destination, options: .atomic)
    }

    func importMP3(_ source: URL, id: String, owner: String) async throws {
        guard source.pathExtension.lowercased() == "mp3", id.hasPrefix("mp3-") else { throw DataError.media }
        let asset = AVURLAsset(url: source)
        let audio = try await asset.loadTracks(withMediaType: .audio)
        guard !audio.isEmpty, try await asset.load(.isPlayable) else { throw DataError.media }

        let metadata = (try? await asset.load(.commonMetadata)) ?? []
        let artwork = metadata.first { item in item.commonKey == .commonKeyArtwork }
        let bytes = try? await artwork?.load(.dataValue)
        try await download(source, id: id, owner: owner)
        let cover = audioFile(id, owner: owner).appendingPathExtension("cover")
        if let bytes, bytes.count <= 10_000_000 {
            try? bytes.write(to: cover, options: .atomic)
        } else {
            try? FileManager.default.removeItem(at: cover)
        }
    }

    func removeDownload(_ id: String, owner: String) throws {
        if let file = downloadedURL(id, owner: owner) {
            try FileManager.default.removeItem(at: file)
            try? FileManager.default.removeItem(at: file.appendingPathExtension("cover"))
        }
    }
}
