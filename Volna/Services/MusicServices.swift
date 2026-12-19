import Foundation

// Каталог доступен гостям. Для личной медиатеки нужен токен владельца.
protocol CatalogSource {
    func catalog() async throws -> Catalog
}

protocol LibraryCloud {
    func library(owner: String, token: String) async throws -> ([String], [Playlist], Bool)
    func saveLibrary(_ state: LibraryState, session: AuthSession, token: String) async throws
}

protocol TokenProvider {
    func token(owner: String) async throws -> String
}

protocol AccountService: TokenProvider {
    func signIn(email: String, password: String, register: Bool) async throws -> AuthSession
    func signOut() async throws
}

protocol DataCache {
    func load<T: Decodable & Sendable>(_ type: T.Type, key: String) async throws -> T?
    func save<T: Encodable & Sendable>(_ value: T, key: String) async throws
}

protocol AudioFiles {
    func downloadedURL(_ id: String, owner: String) async -> URL?
    func download(_ source: URL, id: String, owner: String) async throws
    func removeDownload(_ id: String, owner: String) async throws
    func importMP3(_ source: URL, id: String, owner: String) async throws
}

extension FirestoreService: CatalogSource, LibraryCloud {}
extension AuthService: AccountService {}
extension LocalStore: DataCache, AudioFiles {}
