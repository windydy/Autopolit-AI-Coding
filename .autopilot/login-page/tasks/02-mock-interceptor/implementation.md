# Task 02: mock-interceptor — Implementation Report (Quality Review Fixes)

## status: DONE

## files_produced
- `.autopilot/login-page/tasks/02-mock-interceptor/implementation.md` — this report

## files_changed
- `DemoApp/DemoApp/MockURLProtocol.swift` — quality review fixes applied
- `DemoApp/DemoApp/MockRouter.swift` — quality review fixes applied

## AC Status

### AC1: Requests to mock.example.com are intercepted by MockURLProtocol — PASS
**Evidence**: `canInit(with:)` checks `request.url?.host == "mock.example.com"`. Unchanged by this fix.

### AC2: MockRouter returns correct JSON for 6 registered routes — PASS
**Evidence**: `registerAll()` registers 6 routes. JSON factories now use `guard let ... else { fatalError(...) }` instead of force-unwrap (C3 fix).

### AC3: Delayed responses use correct URLSession delegate callbacks — PASS
**Evidence**: Delayed path now wraps all three `client?` callbacks inside `await MainActor.run { ... }` ensuring thread safety (C2 fix).

### AC4: `stopLoading()` cancels pending async work — PASS
**Evidence**: New `pendingTask: Task<Void, Never>?` property saved in `startLoading()`, cancelled in `stopLoading()` (M1 fix).

### AC5: Unmatched routes return a 404 JSON error response — PASS
**Evidence**: The `guard let response` else branch now returns an `HTTPURLResponse(statusCode: 404)` with descriptive error JSON instead of a generic `badServerResponse` (M2 fix).

## build_passed: N/A
## lint_passed: N/A
## tests_summary: N/A
## concerns: []

## 经验教训 (Lessons Learned from Quality Review)

### 已修复问题

| 级别 | 编号 | 描述 | 文件 | 修复内容 |
|------|------|------|------|----------|
| CRITICAL | C1 | 缺少 URLProtocol.registerClass 调用 | MockURLProtocol.swift | 新增 `static func register()` 封装 `URLProtocol.registerClass(MockURLProtocol.self)`，供 Task 04 中 SceneDelegate 调用 |
| CRITICAL | C2 | 线程不安全的 client 回调 | MockURLProtocol.swift | 延迟路径的回调包裹在 `await MainActor.run { ... }` 中，确保主线程执行 |
| CRITICAL | C3 | JSON 工厂函数中的 force-unwrap | MockRouter.swift | 6 个 `*.data(using: .utf8)!` 改为 `guard let data = ... else { fatalError("MockRouter: invalid JSON for route ...") }` |
| MAJOR | M1 | stopLoading() 未取消 Task | MockURLProtocol.swift | 新增 `pendingTask: Task<Void, Never>?` 属性，`startLoading()` 保存引用，`stopLoading()` 调用 `cancel()` |
| MAJOR | M2 | 未匹配路由返回模糊错误 | MockURLProtocol.swift | `startLoading()` 中 else 分支返回 404 JSON 响应，包含方法+路径描述信息 |
| MAJOR | M3 | routes 字典无并发保护 | MockRouter.swift | MockRouter 类添加 `@MainActor` 标记，确保所有路由操作在主线程安全执行 |

### 额外改进

- `MockURLProtocol` 类也添加了 `@MainActor` 标记，与 MockRouter 保持一致的主线程约束
- 延迟路径中的 `Task.sleep` 增加了 `Task.isCancelled` 检查，取消后不再发送回调
