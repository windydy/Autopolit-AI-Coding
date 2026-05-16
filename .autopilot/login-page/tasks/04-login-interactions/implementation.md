# Task 04: Login Interactions — Implementation Report

## Summary

Added protocol validation, quick-login network request, phone-login navigation, and SceneDelegate root VC setup.

## Changes

### 1. `LoginViewController.swift` (modified)

- **`viewDidLoad`**: Added `MockRouter.shared.registerAll()` call (spec 3.2) and `fetchAgreements()` call.
  - *Note*: `MockURLProtocol.register()` was removed from here to avoid duplicate registration; it is already called in `SceneDelegate.swift` at a more appropriate lifecycle point.
- **`quickLoginTapped()`**: Replaced placeholder with full network flow:
  - Agreement check → Toast if unchecked
  - POST to `https://mock.example.com/api/auth/quick-login`
  - Button disabled during request (debounce)
  - Decode `LoginResponse<LoginData>`
  - code 0 → save token to UserDefaults, show "登录成功" Toast
  - code 4006 → push `PhoneLoginPlaceholderViewController`
  - Other codes → show `response.message` as Toast
- **`phoneLoginTapped()`**: Agreement check → Toast if unchecked, else push `PhoneLoginPlaceholderViewController`.
- **`fetchAgreements()`**: New method. GET `https://mock.example.com/api/user/agreements`, decode `LoginResponse<AgreementData>`, print result. Closure captures `[weak self]` to prevent retain cycle.

### 2. `PhoneLoginPlaceholderViewController.swift` (new)

- Simple placeholder VC with white background + centered UILabel "手机号登录页 - 开发中".
- Will be replaced by full phone login page in Task 05.

### 3. `SceneDelegate.swift` (modified)

- `scene(_:willConnectTo:)`: Register `MockURLProtocol`, create `LoginViewController` embedded in `UINavigationController`, set as `window.rootViewController`.

## Quality Review Fixes Applied

| Issue | Fix |
|-------|-----|
| Q-01: Missing `[weak self]` in `fetchAgreements` closure | Added `[weak self]` capture + `guard let self = self else { return }` |
| Q-02: Duplicate `MockURLProtocol.register()` | Removed from `LoginViewController.viewDidLoad`; kept in `SceneDelegate.scene(_:willConnectTo:)` only. Replaced with `MockRouter.shared.registerAll()` in `viewDidLoad` per spec 3.2. |

## AC Verification

```yaml
status: DONE
files_changed:
  - DemoApp/DemoApp/LoginViewController.swift
  - DemoApp/DemoApp/PhoneLoginPlaceholderViewController.swift
  - DemoApp/DemoApp/SceneDelegate.swift
ac_status:
  - ac: AC1
    status: PASS
    evidence: quickLoginTapped() checks isAgreementChecked first; if false, calls Toast.show("请先同意用户协议和隐私协议") and returns.
  - ac: AC2
    status: PASS
    evidence: After agreement check passes, quickLoginTapped() constructs POST URLRequest to mock endpoint and resumes URLSession dataTask.
  - ac: AC3
    status: PASS
    evidence: On code 0, extracts response.data?.token and assigns to UserDefaults.standard.loginToken (Task 01 extension).
  - ac: AC4
    status: PASS
    evidence: On code 4006, instantiates PhoneLoginPlaceholderViewController and pushes via navigationController?.pushViewController(_:animated:).
  - ac: AC5
    status: PASS
    evidence: SceneDelegate creates LoginViewController, wraps in UINavigationController, assigns to window.rootViewController, and calls makeKeyAndVisible().
build_passed: N/A
lint_passed: N/A
tests_summary: N/A
concerns: []
```
