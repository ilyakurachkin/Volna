import Foundation

struct FirestoreService {
    static let projectID = "volna-6abae"
    private let project: String
    private let httpSession: URLSession

    init(project: String, httpSession: URLSession = .shared) {
        self.project = project
        self.httpSession = httpSession
    }

    private var database: String { "projects/\(project)/databases/(default)" }
    private var base: String { "https://firestore.googleapis.com/v1/\(database)/documents" }

    func catalog() async throws -> Catalog {
        async let tracks: [Track] = list("tracks")
        async let artists: [Artist] = list("artists")
        async let picks: Playlist? = get("playlists/studio-picks")
        async let night: Playlist? = get("playlists/late-night")
        let (songs, first, second, bands) = try await (tracks, picks, night, artists)
        var playlists: [Playlist] = []
        if let first { playlists.append(first) }
        if let second { playlists.append(second) }
        return Catalog(tracks: songs, playlists: playlists, artists: bands)
    }

    func library(owner: String, token: String) async throws -> ([String], [Playlist], Bool) {
        struct Favorites: Decodable { let trackIDs: [String] }
        struct Playlists: Decodable { let items: [Playlist] }
        async let favorites: Favorites? = get("favorites/\(owner)", token: token)
        async let playlists: Playlists? = get("playlists/library-\(owner)", token: token)
        let (likes, lists) = try await (favorites, playlists)
        return (likes?.trackIDs ?? [], lists?.items ?? [], likes == nil || lists == nil)
    }

    func saveLibrary(_ state: LibraryState, session: AuthSession, token: String) async throws {
        struct Playlists: Encodable { let items: [Playlist] }
        let playlists = try JSONEncoder().encode(Playlists(items: state.playlists))
        var fields = try JSONSerialization.jsonObject(with: playlists) as? [String: Any] ?? [:]
        let uid = session.uid
        fields["owner"] = uid
        let documents: [(String, [String: Any])] = [
            ("users/\(uid)", ["email": session.email]),
            ("favorites/\(uid)", ["trackIDs": state.favorites]),
            ("playlists/library-\(uid)", fields)
        ]
        // Обновляем профиль, избранное и плейлисты одним запросом.
        var writes: [[String: Any]] = []
        for (path, values) in documents {
            let update: [String: Any] = [
                "name": "\(database)/documents/\(path)",
                "fields": values.mapValues(Self.encode)
            ]
            writes.append(["update": update])
        }
        let body = try JSONSerialization.data(withJSONObject: ["writes": writes])
        _ = try await HTTPClient.request(HTTPClient.url(base + ":commit"), method: "POST", token: token, body: body, session: httpSession)
    }

    // MARK: - Чтение документов

    private func get<T: Decodable>(_ path: String, token: String? = nil) async throws -> T? {
        do {
            let data = try await HTTPClient.request(HTTPClient.url(base + "/" + path), token: token, session: httpSession)
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw DataError.response }
            return try decode(object, as: T.self)
        } catch DataError.http(404, _) { return nil }
    }

    private func list<T: Decodable>(_ collection: String) async throws -> [T] {
        var result: [T] = []
        var cursor: String?
        repeat {
            var query = [URLQueryItem(name: "pageSize", value: "100")]
            if let cursor { query.append(.init(name: "pageToken", value: cursor)) }
            let url = try HTTPClient.url(base + "/" + collection, query: query)
            let data = try await HTTPClient.request(url, session: httpSession)
            guard let page = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw DataError.response }
            let documents = page["documents"] as? [[String: Any]] ?? []
            for document in documents {
                let item = try decode(document, as: T.self)
                result.append(item)
            }
            cursor = page["nextPageToken"] as? String
        } while cursor?.isEmpty == false
        return result
    }

    // MARK: - Преобразование данных Firestore

    private func decode<T: Decodable>(_ document: [String: Any], as type: T.Type) throws -> T {
        guard let name = document["name"] as? String, let id = name.split(separator: "/").last,
              let fields = document["fields"] as? [String: Any] else { throw DataError.response }
        var values = fields.mapValues(Self.decodeValue)
        values["id"] = String(id)
        let data = try JSONSerialization.data(withJSONObject: values)
        return try JSONDecoder().decode(type, from: data)
    }

    private static func decodeValue(_ value: Any) -> Any {
        guard let value = value as? [String: Any] else { return NSNull() }
        if let string = value["stringValue"] { return string }
        if let number = value["integerValue"] as? String, let parsed = Int(number) { return parsed }
        if let array = value["arrayValue"] as? [String: Any] {
            let items = array["values"] as? [Any] ?? []
            return items.map(decodeValue)
        }
        if let map = value["mapValue"] as? [String: Any] {
            return (map["fields"] as? [String: Any] ?? [:]).mapValues(decodeValue)
        }
        return NSNull()
    }

    private static func encode(_ value: Any) -> [String: Any] {
        if let value = value as? String { return ["stringValue": value] }
        if let value = value as? [Any] { return ["arrayValue": ["values": value.map(encode)]] }
        if let value = value as? [String: Any] { return ["mapValue": ["fields": value.mapValues(encode)]] }
        return ["nullValue": NSNull()]
    }
}
