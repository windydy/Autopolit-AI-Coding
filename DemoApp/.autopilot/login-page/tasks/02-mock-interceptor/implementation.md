# Task 02: Mock Interceptor — Implementation Report

## Status: DONE

## Files Produced

| File | Purpose |
|------|---------|
| `DemoApp/DemoApp/MockRouter.swift` | Singleton router mapping 6 mock endpoints (METHOD + path) to JSON responses with optional delay |
| `DemoApp/DemoApp/MockURLProtocol.swift` | URLProtocol subclass that intercepts `mock.example.com` requests and returns MockRouter responses |

## AC Verification

### AC1: POST /api/auth/quick-login returns predefined JSON
**PASS** — Route key `"POST /api/auth/quick-login"` maps to `quickLoginSuccessJSON()` which returns the full success response with token, refreshToken, expiresIn, isNewUser, and user object.

### AC2: POST /api/auth/send-sms returns JSON with smsCode: "123456"
**PASS** — Route key `"POST /api/auth/send-sms"` maps to `sendSmsSuccessJSON()` returning `{"code":0,"message":"success","data":{"smsCode":"123456","expiresIn":300,"resendAfter":60}}`.

### AC3: GET /api/user/agreements returns agreements JSON
**PASS** — Route key `"GET /api/user/agreements"` maps to `agreementsSuccessJSON()` returning userAgreement + privacyPolicy with title, url, version, updateTime.

### AC4: Non-mock domains NOT intercepted
**PASS** — `MockURLProtocol.canInit(with:)` returns `true` only when `request.url?.host == "mock.example.com"`. Requests to `api.example.com` or any other host bypass the protocol.

### AC5: MockRouter.match() distinguishes POST vs GET
**PASS** — Route keys use `"METHOD /path"` format. `match()` constructs the key from `request.httpMethod` + `url.path`. E.g. `"POST /api/auth/quick-login"` and `"GET /api/auth/quick-login"` are distinct keys. Only the registered combination matches.

## Design Notes

- **MockResponse** is a simple struct holding `jsonData: Data` and `delay: TimeInterval` (defaults to 0).
- **MockRouter** uses private factory methods to generate JSON Data on registration, keeping the route table clean.
- **MockURLProtocol.startLoading()** uses `Task.sleep` for async delay simulation, avoiding blocking the calling thread.
- Registration happens automatically in `MockRouter.init()` (called once via `static let shared`).
- No external dependencies beyond Foundation. Compatible with iOS 14+.
