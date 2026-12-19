import Foundation

actor AuthService {
    private let config: FirebaseConfig
    private var current: AuthSession?

    init(config: FirebaseConfig, session: AuthSession?) {
        self.config = config
        current = session
    }

    func signIn(email: String, password: String, register: Bool) async throws -> AuthSession {
        struct Response: Decodable {
            let localId, email, idToken, refreshToken, expiresIn: String
        }
        let action = register ? "signUp" : "signInWithPassword"
        let url = try HTTPClient.url("https://identitytoolkit.googleapis.com/v1/accounts:" + action,
                                     query: [.init(name: "key", value: config.apiKey)])
        let body = try JSONSerialization.data(withJSONObject: [
            "email": email, "password": password, "returnSecureToken": true
        ])
        let data = try await HTTPClient.request(url, method: "POST", body: body)
        let result = try JSONDecoder().decode(Response.self, from: data)
        let session = AuthSession(uid: result.localId, email: result.email, idToken: result.idToken,
                                  refreshToken: result.refreshToken, expires: Date().addingTimeInterval(Double(result.expiresIn) ?? 3600),
                                  projectID: config.projectID)
        try SessionVault.write(session)
        current = session
        return session
    }

    func token(owner: String) async throws -> String {
        guard let current, current.uid == owner else { throw CancellationError() }
        // Обновляем токен заранее, чтобы он не истёк во время запроса.
        if current.expires.timeIntervalSinceNow > 60 { return current.idToken }
        struct Response: Decodable {
            let id_token, refresh_token, expires_in: String
        }
        let url = try HTTPClient.url("https://securetoken.googleapis.com/v1/token",
                                     query: [.init(name: "key", value: config.apiKey)])
        var form = URLComponents()
        form.queryItems = [.init(name: "grant_type", value: "refresh_token"),
                           .init(name: "refresh_token", value: current.refreshToken)]
        let body = form.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        let data = try await HTTPClient.request(url, method: "POST", body: body,
                                                contentType: "application/x-www-form-urlencoded")
        guard self.current?.uid == owner else { throw CancellationError() }
        if let latest = self.current, latest.expires > current.expires { return latest.idToken }
        let result = try JSONDecoder().decode(Response.self, from: data)
        let renewed = AuthSession(uid: owner, email: current.email, idToken: result.id_token,
                                  refreshToken: result.refresh_token,
                                  expires: Date().addingTimeInterval(Double(result.expires_in) ?? 3600),
                                  projectID: config.projectID)
        try SessionVault.write(renewed)
        self.current = renewed
        return renewed.idToken
    }

    func signOut() throws {
        try SessionVault.clear()
        current = nil
    }
}
