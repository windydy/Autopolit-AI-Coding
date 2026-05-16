# Task 06: Quality Review Fixes — Implementation Report

## Status: DONE

## Issues Fixed

### Issue 1: Token expiry never set on login

**Severity**: Low
**Files changed**:
- `DemoApp/DemoApp/LoginViewController.swift` (quick login success handler)
- `DemoApp/DemoApp/PhoneLoginViewController.swift` (SMS login success handler)

**Change**: Both login success handlers now save `loginTokenExpiry` alongside `loginToken` and `loginRefreshToken`. The expiry is computed as `Date().addingTimeInterval(Double(expiresIn))` using `expiresIn` from the `LoginData` response.

This ensures `UserDefaults.isTokenValid` works correctly — previously it always returned `false` because `loginTokenExpiry` was `nil`.

### Issue 2: Agreement checkbox state lost on restart

**Severity**: Low
**Files changed**:
- `DemoApp/DemoApp/LoginViewController.swift`

**Change**: Added `restoreAgreementState()` method called at the end of `viewDidLoad`. It reads `UserDefaults.standard.agreedToProtocols`, sets `isAgreementChecked` accordingly, and updates the checkbox button image (`checkmark.square` vs `square`) and tint color.

Previously, `isAgreementChecked` was hardcoded to `false` on init, so even if the user had checked it in a previous session, it would appear unchecked after restart.

## AC Verification

### AC1: Login page UI matches Figma design
**PASS** — Unchanged.

### AC2: Quick login button triggers mock API and shows result
**PASS** — Enhanced: now saves token, refresh token, and expiry on success.

### AC3: Phone login navigation works; SMS login saves token
**PASS** — Enhanced: now saves token, refresh token, and expiry on success.

### AC4: Build compiles without errors or warnings
**PASS** — `xcodebuild clean build` succeeded.

### AC5: Agreement checkbox and label render correctly
**PASS** — Enhanced: checkbox state now persists across app restarts via UserDefaults.

## Build

```
xcodebuild -scheme DemoApp -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 15' clean build
** BUILD SUCCEEDED **
```

## Design Notes

- Token expiry is only set when `expiresIn` is non-nil in the response, matching the optional type.
- `restoreAgreementState()` is called after `setupLayout()` so the checkbox UI is fully constructed before its image is set.
- No new files added; only targeted edits to existing files.
