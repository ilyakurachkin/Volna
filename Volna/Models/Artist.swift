import Foundation

struct Artist: Codable, Identifiable {
    let id: String
    let name: String
    let genre: String
    let description: String?
}
