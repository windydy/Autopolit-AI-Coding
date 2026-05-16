# Task 06: Integration Tests - Quality Check (Re-inspection)

## Status: PASS (all findings resolved)

## 1. Prior Findings Verification

### 1.1 ISSUE 1 (LOW) -- loginTokenExpiry never saved -- RESOLVED

**Before**: `quickLoginTapped` and `loginButtonTapped` only saved `loginToken` and `loginRefreshToken`. `loginTokenExpiry` was never assigned, causing `isTokenValid` to always return `false`.

**Fix verified in LoginViewController.swift** (lines 260-265):
```swift
if let token = response.data?.token {
    UserDefaults.standard.loginToken = token
    UserDefaults.standard.loginRefreshToken = response.data?.refreshToken
    if let expiresIn = response.data?.expiresIn {
        UserDefaults.standard.loginTokenExpiry = Date().addingTimeInterval(Double(expiresIn))
    }
```

**Fix verified in PhoneLoginViewController.swift** (lines 310-315):
```swift
if let token = response.data?.token {
    UserDefaults.standard.loginToken = token
    UserDefaults.standard.loginRefreshToken = response.data?.refreshToken
    if let expiresIn = response.data?.expiresIn {
        UserDefaults.standard.loginTokenExpiry = Date().addingTimeInterval(Double(expiresIn))
    }
```

Both login success paths now assign `loginTokenExpiry` using `Date().addingTimeInterval(Double(expiresIn))`. The guard `if let expiresIn` ensures we only set it when the server provides a value. `isTokenValid` in `UserDefaults+Login.swift` (line 43-47) will now correctly evaluate token expiry.

**Verdict: FIXED. No residual issues.**

### 1.2 ISSUE 2 (LOW) -- Protocol checkbox state lost after restart -- RESOLVED

**Before**: `isAgreementChecked` was initialized as `false` (line 113 default). After app restart, the checkbox always appeared unchecked even though `UserDefaults.agreedToProtocols` persisted `true`.

**Fix verified in LoginViewController.swift**:
- `viewDidLoad` (line 124) calls `restoreAgreementState()` at the end of setup.
- `restoreAgreementState()` (lines 316-322) reads `UserDefaults.standard.agreedToProtocols`, sets `isAgreementChecked`, and updates the checkbox UI (image + tint color) to match.
- `agreementCheckboxTapped()` (line 304) persists the toggled state: `UserDefaults.standard.agreedToProtocols = isAgreementChecked`.

The round-trip is complete: save on tap, restore on launch. Checkbox state now survives app restarts.

**Verdict: FIXED. No residual issues.**

## 2. Security Review

### 2.1 Token Storage -- PASS
- Tokens stored in `UserDefaults` as plaintext. Acceptable for demo project. Production should use Keychain.
- `clearLoginSession()` correctly removes all three keys: `loginToken`, `loginRefreshToken`, `loginTokenExpiry`.

## 3. Memory Review

### 3.1 Retain Cycles -- PASS
- All URLSession dataTask closures use `[weak self]`:
  - `LoginViewController.quickLoginTapped` line 232
  - `LoginViewController.fetchAgreements` line 328
  - `PhoneLoginViewController.sendCodeButtonTapped` line 204
  - `PhoneLoginViewController.loginButtonTapped` line 281
- `PhoneLoginViewController.countdownTimer` closure uses `[weak self]` (line 347)
- `deinit` invalidates and nils `countdownTimer` (lines 103-106)

### 3.2 Timer Lifecycle -- PASS
- `startCountdown` invalidates existing timer before creating new one (line 346)
- `stopCountdown` invalidates and nils the timer (lines 358-360)

## 4. Concurrency Review

### 4.1 Main Thread UI Updates -- PASS
- All UI updates in network callbacks dispatched via `DispatchQueue.main.async` in both controllers.
- `MockURLProtocol` and `MockRouter` are marked `@MainActor`.

## 5. Error Handling Review

### 5.1 Network / JSON / Input Validation -- PASS
- All dataTask closures handle `error`, empty `data`, and `JSONDecoder` failure with Toast messages.
- Phone number: 11-digit check, decimal-digits-only filter.
- SMS code: 6-digit check.
- Double-tap prevention via `isSendingCode` and `isLoggingIn` guards.

## 6. AC Verification

| AC | Status | Evidence |
|----|--------|----------|
| AC1: Quick login flow | PASS | protocol check -> POST quick-login -> code 0 saves token + expiry -> Toast; code 4006 pushes PhoneLoginViewController |
| AC2: Phone login flow with countdown | PASS | send-sms -> 60s countdown Timer -> sms-login -> saves token + expiry -> pop; Timer invalidated in deinit |
| AC3: Mock 6 routes covered | PASS | MockRouter.registerAll() defines all 6 routes; URL/method/path verified |
| AC4: No compile warnings | PASS | xcodebuild BUILD SUCCEEDED with 0 warnings |
| AC5: No crashes | PASS | deinit invalidates Timer; all network closures use [weak self]; MockURLProtocol.stopLoading cancels pending Task |

## 7. Summary

### Issues Found: 0

Both previously identified LOW-severity findings have been resolved:
1. **loginTokenExpiry** is now set on both login success paths (quick-login and sms-login).
2. **Protocol agreement state** is restored from UserDefaults on `viewDidLoad` via `restoreAgreementState()`.

### Observations (no action needed)
- Nested `DispatchQueue.main.async` in `sendCodeButtonTapped` error path (harmless).
- `UIColor(hex:)` private extension duplicated in both controllers (both `private`, no conflict).
- `MockRouter.shared.registerAll()` called in `viewDidLoad` is redundant (already called in `MockRouter.init()`), but harmless.
- `refresh-token` and `logout` mock routes registered but unused (reserved for future).
