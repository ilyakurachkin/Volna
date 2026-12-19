import Foundation

enum DataError: LocalizedError {
    case response, keychain, configuration, media, http(Int, String)

    var errorDescription: String? {
        switch self {
        case .response: return String(localized: "The server returned incomplete data.")
        case .keychain: return String(localized: "Couldn’t save your session on this device.")
        case .configuration: return String(localized: "Connect a Firebase project to sign in.")
        case .media: return String(localized: "Audio file unavailable.")
        case let .http(status, code):
            switch code {
            case "EMAIL_EXISTS": return String(localized: "This email is already registered.")
            case "INVALID_EMAIL": return String(localized: "Check your email address.")
            case "EMAIL_NOT_FOUND", "INVALID_PASSWORD", "INVALID_LOGIN_CREDENTIALS":
                return String(localized: "Check your email and password.")
            case "USER_DISABLED": return String(localized: "This account has been disabled.")
            case "OPERATION_NOT_ALLOWED": return String(localized: "Email sign-in is disabled in Firebase.")
            default: return String(format: String(localized: "Server error (%d)."), status)
            }
        }
    }
}

enum HTTPClient {
    static func validate(_ response: URLResponse, data: Data? = nil) throws {
        guard let response = response as? HTTPURLResponse else { throw DataError.response }
        guard !(200..<300).contains(response.statusCode) else { return }
        var body: [String: Any]?
        if let data {
            body = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        }
        let message = (body?["error"] as? [String: Any])?["message"] as? String ?? ""
        throw DataError.http(response.statusCode, message)
    }

    static func request(_ url: URL, method: String = "GET", token: String? = nil,
                        body: Data? = nil, contentType: String = "application/json",
                        session: URLSession = .shared) async throws -> Data {
        var request = URLRequest(url: url, timeoutInterval: 15)
        request.httpMethod = method
        request.httpBody = body
        if body != nil { request.setValue(contentType, forHTTPHeaderField: "Content-Type") }
        if let token { request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization") }
        let (data, response) = try await session.data(for: request)
        try validate(response, data: data)
        return data
    }

    static func url(_ base: String, query: [URLQueryItem] = []) throws -> URL {
        guard var components = URLComponents(string: base) else { throw DataError.configuration }
        if !query.isEmpty { components.queryItems = query }
        guard let url = components.url else { throw DataError.configuration }
        return url
    }
}
