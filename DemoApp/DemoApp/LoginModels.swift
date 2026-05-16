//
//  LoginModels.swift
//  DemoApp
//
//  Created by yang on 2026/5/14.
//

import Foundation

// MARK: - Generic API Response

/// Generic wrapper for all API responses: { code, message, data }
struct LoginResponse<T: Codable>: Codable {
    let code: Int
    let message: String
    let data: T?
}

// MARK: - Login Data

/// Response payload for successful login/token-refresh operations
struct LoginData: Codable {
    let token: String?
    let refreshToken: String?
    let expiresIn: Int?
    let isNewUser: Bool?
    let user: UserInfo?
}

/// Response payload for quick-login device-unbound error
struct QuickLoginErrorData: Codable {
    let needPhoneLogin: Bool?
}

/// Response payload for send-sms errors (e.g. rate limit)
struct SendSmsErrorData: Codable {
    let resendAfter: Int?
}

// MARK: - User Info

/// User profile returned after successful login
struct UserInfo: Codable {
    let userId: String?
    let nickname: String?
    let avatar: String?
    let phoneBound: Bool?
    let phone: String?
}

// MARK: - SMS Send Data

/// Response payload for successful send-sms request
struct SmsSendData: Codable {
    let smsCode: String?
    let expiresIn: Int?
    let resendAfter: Int?
}

// MARK: - Agreement Data

/// Response payload for GET /api/user/agreements
struct AgreementData: Codable {
    let userAgreement: AgreementItem?
    let privacyPolicy: AgreementItem?

    struct AgreementItem: Codable {
        let title: String?
        let url: String?
        let version: String?
        let updateTime: String?
    }
}
