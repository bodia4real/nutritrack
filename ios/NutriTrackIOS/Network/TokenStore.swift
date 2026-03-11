import Foundation

final class TokenStore {
    static let shared = TokenStore()

    private let tokenKey = "nutritrack_jwt_token"
    private let defaults = UserDefaults.standard

    private init() {}

    var token: String? {
        defaults.string(forKey: tokenKey)
    }

    var isAuthenticated: Bool {
        token != nil
    }

    func save(_ token: String) {
        defaults.set(token, forKey: tokenKey)
    }

    func clear() {
        defaults.removeObject(forKey: tokenKey)
    }
}
