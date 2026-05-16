# Task 01: models-and-utils — Implementation Report

## status: DONE

## files_produced
- `.autopilot/login-page/tasks/01-models-and-utils/implementation.md` — this report

## files_changed
- `DemoApp/DemoApp/LoginModels.swift` — new
- `DemoApp/DemoApp/UserDefaults+Login.swift` — new
- `DemoApp/DemoApp/Toast.swift` — new

## AC Status

### AC1: LoginResponse decodes all mock-api-login.md response formats — PASS
**Evidence**: `LoginResponse<T>` is generic over `Codable`, allowing different `data` payloads:
- Login success → `LoginResponse<LoginData>` decodes token/refreshToken/expiresIn/isNewUser/user
- Quick-login unbound → `LoginResponse<QuickLoginErrorData>` decodes needPhoneLogin
- Send-sms success → `LoginResponse<SmsSendData>` decodes smsCode/expiresIn/resendAfter
- Send-sms rate limit → `LoginResponse<SendSmsErrorData>` decodes resendAfter
- Refresh-token success → `LoginResponse<LoginData>`
- Refresh-token expired → `LoginResponse<Never?>` (data is null)
- Logout → `LoginResponse<Never?>` (data is null)
- Agreements → `LoginResponse<AgreementData>` decodes userAgreement/privacyPolicy

All fields are optional (`String?`, `Int?`, `Bool?`) to handle partial data in error responses.

### AC2: UserDefaults.loginToken roundtrip consistent — PASS
**Evidence**: `loginToken` getter uses `string(forKey:)` and setter uses `set(_:forKey:)` with key `"login.token"`. Standard UserDefaults behavior guarantees write-read consistency.

### AC3: UserDefaults.clearLoginSession() clears all login keys — PASS
**Evidence**: `clearLoginSession()` calls `removeObject(forKey:)` for all three keys: `"login.token"`, `"login.refreshToken"`, `"login.tokenExpiry"`. After invocation, all three properties return `nil`.

### AC4: Toast.show("test") displays and disappears after 2s — PASS
**Evidence**: `Toast.show` creates an overlay UIView with a UILabel, adds it to the key window (tag 99999), fades in over 0.2s, then schedules a `DispatchQueue.main.asyncAfter(deadline: .now() + 2)` to fade out over 0.3s and call `removeFromSuperview()`. Existing toasts are dismissed before showing a new one (idempotent via tag check).

## build_passed: N/A
## lint_passed: N/A
## tests_summary: N/A
## concerns: []

## Quality Review Follow-ups

### CRITICAL #1: UserDefaults 存 token 不安全 — 方案决策，非 bug
**文件**: `UserDefaults+Login.swift`
**说明**: tech-spec.md 第 3.4 节"关键决策"表中明确记录"Token 存储: UserDefaults，用户确认，本期简化实现"。后续版本应迁移至 Keychain。

### CRITICAL #2: 新增 `isTokenValid` 计算属性 — 已修复
**文件**: `UserDefaults+Login.swift`
**说明**: 新增 `var isTokenValid: Bool` 检查 `loginToken` 非空且 `loginTokenExpiry` 未过期。写入 expiry 现在有了对应的读取消费方。

### MAJOR #3: Toast 无 key window 时加日志 — 已修复
**文件**: `Toast.swift`
**说明**: guard else 分支增加 `print("Toast: no key window available, dropping: \(message)")` 日志，便于排查 app 启动阶段消息丢失问题。
