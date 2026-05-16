# Task 04: Login Interactions — Spec Check Report (Post-Fix Re-evaluation)

## Overall Verdict: PASS

All previously flagged deviations have been resolved. The implementation is consistent with tech-spec.md sections 3.2, 3.3, and 5.4.

---

## Checklist

### 1. SceneDelegate Root VC Setup (Spec 3.2)

| Requirement | Expected | Actual | Status |
|---|---|---|---|
| Register `MockURLProtocol` | `URLProtocol.registerClass(MockURLProtocol)` in `scene(_:willConnectTo:)` | `MockURLProtocol.register()` called at line 19 of `SceneDelegate.swift` | PASS |
| Root VC = `LoginViewController` in `UINavigationController` | LoginVC embedded in UINavigationController, set as `window.rootViewController` | Creates `LoginViewController`, wraps in `UINavigationController`, assigns to `window.rootViewController`, calls `makeKeyAndVisible()` (lines 22-27) | PASS |

### 2. LoginViewController.viewDidLoad (Spec 3.2, 3.3)

| Requirement | Expected | Actual | Status |
|---|---|---|---|
| Call `MockRouter.shared.registerAll()` | Register mock routes in `viewDidLoad` | Called at line 119 of `LoginViewController.swift` | PASS (was DEV, now fixed) |
| `MockURLProtocol.register()` not duplicated in viewDidLoad | Only registered once at app launch | No longer called in `viewDidLoad`; only in `SceneDelegate.scene(_:willConnectTo:)` | PASS (was Q-02, now fixed) |
| GET `/api/user/agreements` | `fetchAgreements()` fires in `viewDidLoad` | Called at line 123 | PASS |

### 3. fetchAgreements Closure (Quality Fix Q-01)

| Requirement | Expected | Actual | Status |
|---|---|---|---|
| `[weak self]` capture in async closure | Prevent retain cycle | Line 313: `URLSession.shared.dataTask(with: url) { [weak self] data, response, error in` + `guard let self = self else { return }` | PASS (was Q-01, now fixed) |

### 4. Quick-Login Flow (Spec 3.2, 3.3, 5.4)

| Requirement | Expected | Actual | Status |
|---|---|---|---|
| Agreement check → unchecked | Toast "请先同意用户协议和隐私协议", flow stops | Line 219: checks `isAgreementChecked`, shows Toast, returns | PASS |
| POST `/api/auth/quick-login` | POST to mock endpoint | Line 227: POST to `https://mock.example.com/api/auth/quick-login`, button disabled during request (line 225) | PASS |
| code 0 → save token to UserDefaults | `UserDefaults.standard.loginToken = token` | Line 260: saves token | PASS |
| code 0 → dismiss / navigate home | dismiss or navigate (placeholder acceptable) | Shows Toast "登录成功" — acceptable for this scope | PASS |
| code 4006 → push PhoneLoginViewController | `pushViewController` | Line 268: pushes `PhoneLoginPlaceholderViewController` — correct placeholder per task scope | PASS |
| Other codes → show message | Toast with `response.message` | Line 271: default case shows `response.message` | PASS |

### 5. Phone-Login Button Tap (Spec 3.2, 5.4)

| Requirement | Expected | Actual | Status |
|---|---|---|---|
| Agreement check → unchecked | Toast, flow stops | Line 284: checks `isAgreementChecked`, shows Toast, returns | PASS |
| Agreement check → pass | push phone login VC | Line 288: pushes `PhoneLoginPlaceholderViewController` | PASS |

### 6. Data Flow Integrity (Spec 3.2)

| Flow | Status |
|---|---|
| `viewDidLoad` → `MockRouter.shared.registerAll()` → routes ready before first request | PASS — explicit call at line 119 ensures routes are populated before `fetchAgreements()` (line 123) fires |
| Protocol check → network request → token storage | PASS |
| Protocol check → 4006 → push phone login | PASS |
| Protocol check → phone login tap → push | PASS |

---

## Resolved Deviations

### DEV-1 (RESOLVED): `MockRouter.shared.registerAll()` now called in viewDidLoad

**Before**: `viewDidLoad` only called `MockURLProtocol.register()`, no `MockRouter` invocation.

**After**: `viewDidLoad` (line 119) calls `MockRouter.shared.registerAll()`. `MockURLProtocol.register()` is now only in `SceneDelegate.scene(_:willConnectTo:)` (line 19).

**Why this is correct**: The spec data flow (3.2) explicitly states `viewDidLoad` should call `MockRouter.shared.registerAll()`. Additionally, `MockURLProtocol.startLoading()` (line 36 of `MockURLProtocol.swift`) calls `MockRouter.shared.match(request)`, so the routes must be populated before any mock request fires. With `registerAll()` called in `viewDidLoad`, routes are guaranteed ready before `fetchAgreements()` runs.

**Note**: `MockRouter`'s `private init()` also calls `registerAll()` (line 34-36 of `MockRouter.swift`), so routes would be lazily initialized on first `.shared` access. The explicit call is still the correct pattern per spec and ensures deterministic ordering.

### MINOR-1 (Unchanged, acceptable): Agreement titles not cached/applied to UI

**Spec**: "GET /api/user/agreements → 缓存协议标题用于底部链接文字"

**Actual**: `fetchAgreements()` decodes and prints agreement titles but does not update `agreementLabel` text (hardcoded in `buildAgreementAttributedString()`).

**Impact**: Cosmetic only. Agreement display/navigation is marked out-of-scope for this task. The network call fires correctly, data is decoded — the UI integration is deferred.

**Severity**: Low — deferred, not functional.

---

## Summary

| Check Area | Result |
|---|---|
| SceneDelegate root VC setup | PASS |
| MockURLProtocol registration (SceneDelegate only, no duplicate) | PASS |
| MockRouter.shared.registerAll() in viewDidLoad | PASS (fixed) |
| fetchAgreements [weak self] | PASS (fixed) |
| Agreement protocol validation (both taps) | PASS |
| Quick-login POST request + debounce | PASS |
| Token storage on code 0 | PASS |
| 4006 branch → push phone login VC | PASS |
| Phone login tap → push placeholder VC | PASS |
| Agreement title caching to UI | MINOR (deferred, cosmetic) |

**Conclusion**: Both quality fixes are correct and do not introduce spec deviations. Task 04 implementation is spec-consistent.
