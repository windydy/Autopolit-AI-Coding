# Task 06: Integration Tests - Implementation Report

## Status: DONE

## 1. Static Integration Check (Call Chain Verification)

All call chains verified end-to-end with no broken links:

### SceneDelegate -> MockURLProtocol -> LoginViewController
- `SceneDelegate.scene(_:willConnectTo:)` calls `MockURLProtocol.register()` (line 19)
- `SceneDelegate` creates `LoginViewController` as UINavigationController root (line 22)

### LoginViewController -> MockURLProtocol -> MockRouter
- `quickLoginTapped()` -> `URLSession.shared.dataTask` with `https://mock.example.com/api/auth/quick-login` (POST)
  - `MockURLProtocol.canInit` matches host `mock.example.com`
  - `MockRouter.match` matches key `POST /api/auth/quick-login`
- `fetchAgreements()` -> `URLSession.shared.dataTask` with `https://mock.example.com/api/user/agreements` (GET)
  - `MockRouter.match` matches key `GET /api/user/agreements`
- `phoneLoginTapped()` -> `navigationController?.pushViewController(PhoneLoginViewController)` (line 289)

### PhoneLoginViewController -> MockURLProtocol -> MockRouter -> UserDefaults -> pop
- `sendCodeButtonTapped()` -> `POST https://mock.example.com/api/auth/send-sms` with body `{"phone": phone}`
  - `MockRouter.match` matches key `POST /api/auth/send-sms`
  - Success -> `startCountdown(seconds: 60)`
- `loginButtonTapped()` -> `POST https://mock.example.com/api/auth/sms-login` with body `{"phone": phone, "smsCode": code, "agreeProtocols": true}`
  - `MockRouter.match` matches key `POST /api/auth/sms-login`
  - Success -> `UserDefaults.standard.loginToken = token` -> `navigationController?.popViewController`

### All imports verified
- LoginViewController.swift: `import UIKit` (uses Foundation types LoginResponse, LoginData, AgreementData via implicit module import)
- PhoneLoginViewController.swift: `import UIKit` (uses LoginResponse, SmsSendData, LoginData)
- All files compile as part of the same module (DemoApp), so cross-file type references resolve automatically

### Method existence verified
- All called methods have corresponding definitions in the same file or same module
- `UserDefaults` extension properties (`loginToken`, `agreedToProtocols`) exist in UserDefaults+Login.swift
- `Toast.show(_:)` exists in Toast.swift
- `UIColor(hex:)` defined as private extension in both LoginViewController.swift and PhoneLoginViewController.swift (no duplication issue since both are `private`)

## 2. Compilation

```
xcodebuild -project DemoApp/DemoApp.xcodeproj -scheme DemoApp \
  -destination 'platform=iOS Simulator,name=iPhone 15' \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO build

Result: BUILD SUCCEEDED
Warnings: 0 (zero)
```

## 3. Mock Router Coverage (AC3)

All 6 API routes from tech-spec.md section 4 are registered and matched:

| # | Method | Path | MockRouter route | Used by | Status |
|---|--------|------|------------------|---------|--------|
| 1 | POST | /api/auth/quick-login | `POST /api/auth/quick-login` | LoginViewController.quickLoginTapped | Covered |
| 2 | POST | /api/auth/sms-login | `POST /api/auth/sms-login` | PhoneLoginViewController.loginButtonTapped | Covered |
| 3 | POST | /api/auth/send-sms | `POST /api/auth/send-sms` | PhoneLoginViewController.sendCodeButtonTapped | Covered |
| 4 | POST | /api/auth/refresh-token | `POST /api/auth/refresh-token` | (Reserved for future use) | Covered |
| 5 | POST | /api/auth/logout | `POST /api/auth/logout` | (Reserved for future use) | Covered |
| 6 | GET | /api/user/agreements | `GET /api/user/agreements` | LoginViewController.fetchAgreements | Covered |

## 4. Lifecycle & Safety Checks

### Timer lifecycle (AC5)
- `PhoneLoginViewController` has `deinit { countdownTimer?.invalidate(); countdownTimer = nil }` (line 103-106)
- `startCountdown` invalidates existing timer before creating new one (line 342)
- `stopCountdown` invalidates and nils the timer (line 355-356)
- Timer closure uses `[weak self]` to prevent retain cycle (line 343)

### Network request lifecycle
- All URLSession dataTask closures use `[weak self]` (LoginViewController lines 231, 314; PhoneLoginViewController lines 204, 281)
- `MockURLProtocol.stopLoading()` cancels pending async Task and nils reference (line 73-76)

### `@MainActor` annotations
- `MockURLProtocol` and `MockRouter` are marked `@MainActor`
- All UI updates in network callbacks are dispatched to `DispatchQueue.main.async`

### Minor observations (no action needed)
- `LoginViewController.viewDidLoad` calls `MockRouter.shared.registerAll()` which is redundant since `MockRouter.init()` already calls it. This is harmless -- it just overwrites the same routes with the same data.
- `sendCodeButtonTapped` has a double `DispatchQueue.main.async` nesting (the `defer` block wraps inside a `DispatchQueue.main.async` callback). Harmless but could be simplified.

## 5. AC Verification

| AC | Status | Evidence |
|----|--------|----------|
| AC1: Quick login flow | PASS | Code review confirms: protocol check -> POST quick-login -> code 0 saves token -> Toast "login success"; code 4006 pushes PhoneLoginViewController |
| AC2: Phone login flow with countdown | PASS | Code review confirms: send-sms -> countdown Timer (60s, disabled button, decrementing title) -> sms-login -> saves token -> pop; Timer invalidated in deinit |
| AC3: Mock 6 routes covered | PASS | MockRouter.registerAll() defines all 6 routes; URL/method/ path verified against LoginViewController and PhoneLoginViewController |
| AC4: No compile warnings | PASS | xcodebuild BUILD SUCCEEDED with 0 warnings |
| AC5: No crashes | PASS | deinit invalidates Timer; all network closures use [weak self]; MockURLProtocol.stopLoading cancels pending Task |
