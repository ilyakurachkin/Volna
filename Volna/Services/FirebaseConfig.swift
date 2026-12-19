import Foundation

struct FirebaseConfig: Decodable {
    let projectID: String
    let apiKey: String

    static func load() -> FirebaseConfig? {
        guard let url = Bundle.main.url(forResource: "FirebaseConfig", withExtension: "plist"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? PropertyListDecoder().decode(Self.self, from: data)
    }
}
