import Foundation

struct AuthSession: Codable {
    let uid: String
    let email: String
    let idToken: String
    let refreshToken: String
    let expires: Date
    let projectID: String
}
