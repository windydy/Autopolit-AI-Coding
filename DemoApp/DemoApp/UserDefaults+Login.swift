//
//  UserDefaults+Login.swift
//  DemoApp
//
//  Created by yang on 2026/5/14.
//

import Foundation

extension UserDefaults {

    private enum Keys {
        static let token = "login.token"
        static let refreshToken = "login.refreshToken"
        static let tokenExpiry = "login.tokenExpiry"
        static let agreedToProtocols = "login.agreedToProtocols"
    }

    // MARK: - Token

    var loginToken: String? {
        get { string(forKey: Keys.token) }
        set { set(newValue, forKey: Keys.token) }
    }

    // MARK: - Refresh Token

    var loginRefreshToken: String? {
        get { string(forKey: Keys.refreshToken) }
        set { set(newValue, forKey: Keys.refreshToken) }
    }

    // MARK: - Token Expiry

    var loginTokenExpiry: Date? {
        get { object(forKey: Keys.tokenExpiry) as? Date }
        set { set(newValue, forKey: Keys.tokenExpiry) }
    }

    // MARK: - Session Management

    /// Check whether the current token is present and not expired.
    var isTokenValid: Bool {
        guard let token = loginToken, !token.isEmpty,
              let expiry = loginTokenExpiry else { return false }
        return Date() < expiry
    }

    /// Remove all login-related keys from UserDefaults.
    func clearLoginSession() {
        removeObject(forKey: Keys.token)
        removeObject(forKey: Keys.refreshToken)
        removeObject(forKey: Keys.tokenExpiry)
    }

    // MARK: - Protocol Agreement

    /// Whether the user has agreed to user and privacy protocols.
    var agreedToProtocols: Bool {
        get { bool(forKey: Keys.agreedToProtocols) }
        set { set(newValue, forKey: Keys.agreedToProtocols) }
    }
}
