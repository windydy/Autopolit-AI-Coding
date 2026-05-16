# Task 06: Integration Tests - Spec Check

## Status: PASS

## Verification Summary

This task has no code changes. The domain-developer performed integration verification via code review (confirmed all call chains, compilation, and Mock coverage). This spec-check validates that the review conclusions are correct by independently tracing each call chain in source code.

## 1. Call Chain Verification (against implementation.md)

### SceneDelegate -> MockURLProtocol -> LoginViewController

- `SceneDelegate.scene(_:willConnectTo:)` line 19: `MockURLProtocol.register()` -- **confirmed**
- Line 22: `LoginViewController()` wrapped in `UINavigationController` -- **confirmed**

### LoginViewController -> URLSession -> MockURLProtocol -> MockRouter

- `quickLoginTapped()` (line 227): POST `https://mock.example.com/api/auth/quick-login`
  - `MockURLProtocol.canInit` matches host `mock.example.com` (line 25-27) -- **confirmed**
  - `MockRouter.match` builds key `POST /api/auth/quick-login` (line 69) -- **confirmed**
  - Response decoded as `LoginResponse<LoginData>`, code 0 saves token (line 259-261), code 4006 pushes `PhoneLoginViewController` (line 268) -- **confirmed**

- `fetchAgreements()` (line 312): GET `https://mock.example.com/api/user/agreements`
  - `MockRouter.match` builds key `GET /api/user/agreements` -- **confirmed**
  - Response decoded as `LoginResponse<AgreementData>` -- **confirmed**

- `phoneLoginTapped()` (line 288): pushes `PhoneLoginViewController` -- **confirmed**

### PhoneLoginViewController -> URLSession -> MockURLProtocol -> MockRouter -> UserDefaults -> pop

- `sendCodeButtonTapped()` (line 198): POST `https://mock.example.com/api/auth/send-sms` with body `{"phone": phone}`
  - `MockRouter.match` matches key `POST /api/auth/send-sms` -- **confirmed**
  - Success -> `startCountdown(seconds: 60)` (line 234) -- **confirmed**

- `loginButtonTapped()` (line 274): POST `https://mock.example.com/api/auth/sms-login`
  - `MockRouter.match` matches key `POST /api/auth/sms-login` -- **confirmed**
  - Success -> `UserDefaults.standard.loginToken = token` (line 311) -> `navigationController?.popViewController` (line 314) -- **confirmed**

## 2. Mock Router Coverage (AC3)

All 6 routes from tech-spec.md section 4 are registered in `MockRouter.registerAll()`:

| # | Method | Path | Route Key | Used By | Status |
|---|--------|------|-----------|---------|--------|
| 1 | POST | /api/auth/quick-login | `POST /api/auth/quick-login` | LoginViewController.quickLoginTapped | Covered |
| 2 | POST | /api/auth/sms-login | `POST /api/auth/sms-login` | PhoneLoginViewController.loginButtonTapped | Covered |
| 3 | POST | /api/auth/send-sms | `POST /api/auth/send-sms` | PhoneLoginViewController.sendCodeButtonTapped | Covered |
| 4 | POST | /api/auth/refresh-token | `POST /api/auth/refresh-token` | Reserved | Covered |
| 5 | POST | /api/auth/logout | `POST /api/auth/logout` | Reserved | Covered |
| 6 | GET | /api/user/agreements | `GET /api/user/agreements` | LoginViewController.fetchAgreements | Covered |

Each route has a matching JSON factory method producing valid `{code, message, data}` structure -- **confirmed**.

## 3. Safety Checks

### Timer lifecycle (AC5)
- `PhoneLoginViewController.deinit` line 103: `countdownTimer?.invalidate()` -- **confirmed**
- `startCountdown` line 342: invalidates existing timer before creating new one -- **confirmed**
- `stopCountdown` line 354-356: invalidates and nils timer -- **confirmed**
- Timer closure line 343: uses `[weak self]` -- **confirmed**

### Network request safety
- LoginViewController network closures: `[weak self]` at lines 231, 314 -- **confirmed**
- PhoneLoginViewController network closures: `[weak self]` at lines 204, 281 -- **confirmed**
- `MockURLProtocol.stopLoading` line 73-76: cancels pending Task -- **confirmed**

### @MainActor
- `MockURLProtocol` (line 12): `@MainActor` -- **confirmed**
- `MockRouter` (line 26): `@MainActor` -- **confirmed**
- UI updates dispatched via `DispatchQueue.main.async` in all network callbacks -- **confirmed**

## 4. AC Verification

| AC | Status | Evidence |
|----|--------|----------|
| AC1: Quick login flow | PASS | Source trace: protocol check (line 219) -> POST quick-login (line 227) -> code 0 saves token (line 260) -> Toast; code 4006 pushes PhoneLoginVC (line 268) |
| AC2: Phone login flow with countdown | PASS | Source trace: send-sms (line 198) -> countdown Timer 60s (line 335, disabled button, decrementing title) -> sms-login (line 274) -> saves token (line 311) -> pop (line 314); Timer invalidated in deinit (line 103) |
| AC3: Mock 6 routes covered | PASS | MockRouter.registerAll() (line 39) defines all 6 routes; URL/method/path verified against both VCs |
| AC4: No compile warnings | PASS | Reported by domain-developer: xcodebuild BUILD SUCCEEDED, 0 warnings |
| AC5: No crashes | PASS | deinit invalidates Timer (line 103); all 4 network closures use [weak self]; MockURLProtocol.stopLoading cancels pending Task (line 74) |

## 5. Conclusion

All 5 acceptance criteria are met. The integration call chains between SceneDelegate, LoginViewController, PhoneLoginViewController, MockURLProtocol, MockRouter, UserDefaults+Login, and Toast are complete and correct. No broken links, missing imports, or lifecycle risks found.
