# Spec Check — Task 01: models-and-utils

## Check List (from tech-spec.md Section 3.1)

### 1. Data Layer: `LoginModels` — Codable data models

| Check Item | Spec Requirement | Implementation | Result |
|------------|-----------------|----------------|--------|
| Generic API response wrapper | `LoginResponse` with `{ code, message, data }` structure | `LoginResponse<T: Codable>` with `code: Int`, `message: String`, `data: T?` | PASS |
| Login data payload | `LoginData` with token/refreshToken/expiresIn/isNewUser/user | `LoginData` with all five fields (all optional) | PASS |
| User profile | `UserInfo` model | `UserInfo` with userId/nickname/avatar/phoneBound/phone (all optional) | PASS |
| Additional response types | "等" (etc.) — models for all API response shapes | `QuickLoginErrorData`, `SendSmsErrorData`, `SmsSendData`, `AgreementData` — covers all 6 endpoint response shapes | PASS |
| Conform to Codable | All models Codable | All structs declare `: Codable` | PASS |

### 2. Utility Layer: `UserDefaults+Login` — UserDefaults extension

| Check Item | Spec Requirement (Section 3.3 pseudocode) | Implementation | Result |
|------------|------------------------------------------|----------------|--------|
| Token getter/setter | `var loginToken: String? { get/set }` | `var loginToken: String?` with get/set using `string(forKey:)` / `set(_:forKey:)` | PASS |
| Refresh token getter/setter | `var loginRefreshToken: String? { get/set }` | `var loginRefreshToken: String?` with get/set | PASS |
| Token expiry getter/setter | `var loginTokenExpiry: Date? { get/set }` | `var loginTokenExpiry: Date?` with get/set | PASS |
| Clear session | `func clearLoginSession()` | Removes all three keys (`login.token`, `login.refreshToken`, `login.tokenExpiry`) | PASS |
| Storage keys | Spec pseudocode implies keyed access | Keys are `"login.token"`, `"login.refreshToken"`, `"login.tokenExpiry"` | PASS |

### 3. Utility Layer: `Toast` — Simple toast display

| Check Item | Spec Requirement | Implementation | Result |
|------------|-----------------|----------------|--------|
| Show toast message | "简易 Toast 展示工具，用于协议提示、错误消息" | `Toast.show(_ message: String)` — static method on enum | PASS |
| Display duration | Implied brief display | Fades in 0.2s, auto-removes after 2s with 0.3s fade-out | PASS |
| Idempotent | Not specified, but implementation handles it | Existing toast dismissed before showing new one (tag 99999 check) | PASS (bonus, not spec-violating) |

## Extra Implementation Check

| File | Any spec-extraneous code? | Result |
|------|--------------------------|--------|
| `LoginModels.swift` | No. Contains only the data models listed in spec (LoginResponse, LoginData, UserInfo, and supplementary response types for the 6 API endpoints). | PASS |
| `UserDefaults+Login.swift` | No. Contains exactly the three properties + `clearLoginSession()` as specified in Section 3.3 pseudocode. | PASS |
| `Toast.swift` | No. Contains only the `show(_:)` method. Idempotent behavior (tag-based dismiss) is an implementation detail, not extraneous functionality. | PASS |

## File Count Check

- Spec Section 3.1 lists: `LoginModels.swift`, `UserDefaults+Login.swift`, `Toast.swift` (3 files)
- implementation.md reports: same 3 files
- Actual changed files: same 3 files
- Result: PASS

## Overall Verdict

**All checks PASS.** The implementation is consistent with tech-spec.md Section 3.1 (data layer, utility layer). No required items are missing, no extraneous functionality was added, and all interface signatures match the spec pseudocode.
