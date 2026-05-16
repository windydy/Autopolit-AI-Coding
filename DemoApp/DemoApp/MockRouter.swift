//
//  MockRouter.swift
//  DemoApp
//
//  Created by yang on 2026/5/16.
//

import Foundation

// MARK: - Mock Response

/// A mock response definition with JSON payload and optional delay.
struct MockResponse {
    let jsonData: Data
    let delay: TimeInterval

    init(jsonData: Data, delay: TimeInterval = 0) {
        self.jsonData = jsonData
        self.delay = delay
    }
}

// MARK: - Mock Router

/// Singleton that maps request method + path to predefined mock responses.
@MainActor
final class MockRouter {

    static let shared = MockRouter()

    /// Route table keyed by "METHOD /path".
    private var routes: [String: MockResponse] = [:]

    private init() {
        registerAll()
    }

    /// Register all 6 mock API endpoints.
    func registerAll() {

        // 1. POST /api/auth/quick-login – success
        routes["POST /api/auth/quick-login"] = MockResponse(jsonData: quickLoginSuccessJSON())

        // 2. POST /api/auth/sms-login – success
        routes["POST /api/auth/sms-login"] = MockResponse(jsonData: smsLoginSuccessJSON())

        // 3. POST /api/auth/send-sms – success
        routes["POST /api/auth/send-sms"] = MockResponse(jsonData: sendSmsSuccessJSON())

        // 4. POST /api/auth/refresh-token – success
        routes["POST /api/auth/refresh-token"] = MockResponse(jsonData: refreshTokenSuccessJSON())

        // 5. POST /api/auth/logout – success
        routes["POST /api/auth/logout"] = MockResponse(jsonData: logoutSuccessJSON())

        // 6. GET /api/user/agreements – success
        routes["GET /api/user/agreements"] = MockResponse(jsonData: agreementsSuccessJSON())
    }

    /// Match a URLRequest against the route table. Returns nil when not found.
    func match(_ request: URLRequest) -> MockResponse? {
        guard let url = request.url,
              let method = request.httpMethod,
              let host = url.host,
              host == "mock.example.com"
        else { return nil }

        let path = url.path
        let key = "\(method) \(path)"
        return routes[key]
    }

    // MARK: - JSON Factories

    private func quickLoginSuccessJSON() -> Data {
        let json = """
        {"code":0,"message":"success","data":{"token":"eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...","refreshToken":"rt_x1y2z3","expiresIn":604800,"isNewUser":false,"user":{"userId":"1000002","nickname":"国金用户","avatar":"","phoneBound":true,"phone":"138****8888"}}}
        """
        guard let data = json.data(using: .utf8) else {
            fatalError("MockRouter: invalid JSON for route POST /api/auth/quick-login")
        }
        return data
    }

    private func smsLoginSuccessJSON() -> Data {
        let json = """
        {"code":0,"message":"success","data":{"token":"eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...","refreshToken":"rt_x1y2z3","expiresIn":604800,"isNewUser":false,"user":{"userId":"1000002","nickname":"国金用户","avatar":"","phoneBound":true,"phone":"138****8888"}}}
        """
        guard let data = json.data(using: .utf8) else {
            fatalError("MockRouter: invalid JSON for route POST /api/auth/sms-login")
        }
        return data
    }

    private func sendSmsSuccessJSON() -> Data {
        let json = """
        {"code":0,"message":"success","data":{"smsCode":"123456","expiresIn":300,"resendAfter":60}}
        """
        guard let data = json.data(using: .utf8) else {
            fatalError("MockRouter: invalid JSON for route POST /api/auth/send-sms")
        }
        return data
    }

    private func refreshTokenSuccessJSON() -> Data {
        let json = """
        {"code":0,"message":"success","data":{"token":"eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.new...","refreshToken":"rt_newtoken123","expiresIn":604800}}
        """
        guard let data = json.data(using: .utf8) else {
            fatalError("MockRouter: invalid JSON for route POST /api/auth/refresh-token")
        }
        return data
    }

    private func logoutSuccessJSON() -> Data {
        let json = """
        {"code":0,"message":"success","data":null}
        """
        guard let data = json.data(using: .utf8) else {
            fatalError("MockRouter: invalid JSON for route POST /api/auth/logout")
        }
        return data
    }

    private func agreementsSuccessJSON() -> Data {
        let json = """
        {"code":0,"message":"success","data":{"userAgreement":{"title":"国金证券财富服务用户协议","url":"https://mock.example.com/agreement/user.html","version":"v2.1","updateTime":"2026-03-01T00:00:00Z"},"privacyPolicy":{"title":"隐私协议","url":"https://mock.example.com/agreement/privacy.html","version":"v1.5","updateTime":"2026-03-01T00:00:00Z"}}}
        """
        guard let data = json.data(using: .utf8) else {
            fatalError("MockRouter: invalid JSON for route GET /api/user/agreements")
        }
        return data
    }
}
