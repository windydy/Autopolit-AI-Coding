# 技术方案 - login-page

## 1. 需求摘要

在 DemoApp（Swift / UIKit）中实现登录主屏与手机号验证码登录页：展示品牌与双登录入口、协议勾选校验、快捷登录（固定 deviceId 走 mock）、手机号登录（push 表单页，send-sms + sms-login）。Token 存 UserDefaults；网络走本地 Mock，不依赖远端。协议详情页、首页跳转本期不做。

## 2. 影响模块列表

| 模块 / 文件 | 变更类型 | 关联 AC |
|-------------|----------|---------|
| `DemoApp/SceneDelegate.swift` | 修改 | AC1, AC6 |
| `DemoApp/ViewController.swift` | 保留（入口） | AC1 |
| `DemoApp/LoginViewController.swift` | 新增/重构 | AC1, AC2, AC3, AC4, AC7 |
| `DemoApp/PhoneLoginViewController.swift` | 新增 | AC4, AC5, AC6, AC7 |
| `DemoApp/MockURLProtocol.swift` | 新增 | AC6 |
| `DemoApp/MockRouter.swift` | 新增 | AC6, AC7 |
| `DemoApp/LoginModels.swift` | 新增 | AC3, AC5, AC7 |
| `DemoApp/UserDefaults+Login.swift` | 新增 | AC3 |
| `DemoApp/Toast.swift` | 新增 | AC2, AC7 |
| `DemoApp/Assets.xcassets/BrandLogo` | 复用 | AC1 |

## 3. 技术方案详情

### 3.1 模块划分

| 层级 | 职责 |
|------|------|
| **入口** | `ViewController` 提供「进入登录页」；`SceneDelegate` 注册 Mock、挂载 `UINavigationController` |
| **UI** | `LoginViewController` 主屏；`PhoneLoginViewController` 手机号页（navigation push） |
| **网络 Mock** | `MockURLProtocol` 拦截 `mock.example.com`；`MockRouter` 维护 6 条路由与 JSON |
| **数据** | `LoginModels`（Codable）；`UserDefaults+Login`（token / 协议勾选） |
| **工具** | `Toast` 全局提示 |

### 3.2 数据流

```
App 启动
  SceneDelegate.willConnectTo
    → MockURLProtocol.register()
    → root = UINavigationController(root: ViewController)

ViewController
  → tap「进入登录页」→ push LoginViewController

LoginViewController.viewDidLoad
  → GET https://mock.example.com/api/user/agreements（预拉协议元数据，仅日志/后续扩展）
  → 恢复 UserDefaults.agreedToProtocols 到 checkbox

快捷登录 tap
  → 未勾选协议 → Toast「请先同意用户协议和隐私协议」
  → 已勾选 → POST /api/auth/quick-login
       body: { deviceId: "mock-device-001", agreeProtocols: true }
    → code 0 → 存 loginToken / refreshToken / expiry → Toast「登录成功」
    → code 4006 → push PhoneLoginViewController
    → 其他 code → Toast message

手机号登录 tap
  → 协议校验同上 → push PhoneLoginViewController

PhoneLoginViewController
  → send-sms: POST { phone } → code 0 → 60s 倒计时
  → sms-login: POST { phone, smsCode, agreeProtocols: true }
    → code 0 → 存 token → pop 回上一页
    → code 4003 → Toast「验证码错误，请重新输入」
```

所有 `URLSession.shared` 请求发往 `https://mock.example.com/...`，由 `MockURLProtocol` 在进程内返回 `MockRouter` 固定 JSON，无真实网络。

### 3.3 关键实现路径（伪代码）

```swift
// SceneDelegate — 全局注册 Mock
func scene(_ scene: UIScene, willConnectTo ...) {
    MockURLProtocol.register()
    window.rootViewController = UINavigationController(rootViewController: ViewController())
}

// MockURLProtocol
override class func canInit(with request: URLRequest) -> Bool {
    request.url?.host == "mock.example.com"
}
override func startLoading() {
    guard let mock = MockRouter.shared.match(request) else { /* 404 JSON */ return }
    // 可选 delay 后 didReceive + didLoad + didFinishLoading
}

// LoginViewController — 快捷登录
@objc func quickLoginTapped() {
    guard isAgreementChecked else { Toast.show("请先同意用户协议和隐私协议"); return }
    var req = URLRequest(url: URL(string: "https://mock.example.com/api/auth/quick-login")!)
    req.httpMethod = "POST"
    req.setValue("application/json", forHTTPHeaderField: "Content-Type")
    req.httpBody = encode(["deviceId": "mock-device-001", "agreeProtocols": true])
    URLSession.shared.dataTask(with: req) { data, _, _ in
        let res = decode(LoginResponse<LoginData>.self, from: data)
        if res.code == 0 { UserDefaults.standard.loginToken = res.data?.token; ... }
        else if res.code == 4006 { navigationController?.pushViewController(PhoneLoginViewController(), animated: true) }
        else { Toast.show(res.message) }
    }.resume()
}

// PhoneLoginViewController — 倒计时
func startCountdown(60) {
    sendCodeButton.isEnabled = false
    Timer.scheduledTimer { /* 更新「重新发送(Ns)」*/ }
}
```

### 3.4 关键决策

| 决策点 | 选定方案 | 理由 |
|--------|----------|------|
| Mock 架构 | `URLProtocol`（`MockURLProtocol`）+ `MockRouter` 路由表 | 用户偏好；业务层继续用 `URLSession`，与真实环境一致，路由集中可测 |
| 登录主屏 VC | **新建** `LoginViewController`，不复用模板 `ViewController` | 用户偏好；`ViewController` 仅作 Demo 入口，职责分离 |
| 手机号页呈现 | **navigation push** `PhoneLoginViewController` | 用户偏好；与主屏同一栈，系统返回手势可用 |
| Token 存储 | `UserDefaults`（`UserDefaults+Login`） | requirement 澄清结论 |
| 设备指纹 | 本期固定 `deviceId: "mock-device-001"` | 不做 ATT/指纹，快捷登录仅验证 Mock 链路 |
| UI 构建 | 纯代码 `NSLayoutConstraint`，不用 Storyboard 布局登录页 | DemoApp 现有模式；PRD 尺寸可精确约束 |

## 4. 接口契约

基础 URL：`https://mock.example.com`（仅 Mock 域生效）

公共响应：`{ "code": Int, "message": String, "data": T? }`

| 方法 | 路径 | 请求体 | 成功 data | 业务错误码 |
|------|------|--------|-----------|------------|
| POST | `/api/auth/quick-login` | `{ deviceId, agreeProtocols }` | token, refreshToken, expiresIn, user | 4006 设备未绑定 |
| POST | `/api/auth/sms-login` | `{ phone, smsCode, agreeProtocols }` | 同上 | 4003 验证码错误 |
| POST | `/api/auth/send-sms` | `{ phone }` | smsCode, expiresIn, resendAfter | 4004 发送过于频繁 |
| POST | `/api/auth/refresh-token` | `{ refreshToken }` | token, refreshToken, expiresIn | 4005 token 失效 |
| POST | `/api/auth/logout` | Header `Authorization: Bearer {token}` | null | — |
| GET | `/api/user/agreements` | — | userAgreement, privacyPolicy | — |

Mock 默认返回 `code: 0` 成功 JSON；测试错误码时可在 `MockRouter` 切换对应路由响应体。

## 5. UI 实现方案

### 5.1 UI 信息源

| 项目 | 内容 |
|------|------|
| 项目类型 / 框架 | iOS / UIKit，Auto Layout 纯代码 |
| 设计稿 | PRD 节选：`.autopilot/login-page/inputs/prd-requirements.md` |
| 设计体系 | 本次按 PRD 色值/字号实现，无独立 Design System |

### 5.2 视图结构

**LoginViewController（登录主屏）**

- **根视图**：`view.backgroundColor = #F5F6F8`
- **导航**：`viewWillAppear` 隐藏系统导航栏；左上角自定义返回（`chevron.left`，leading 16pt，safeArea.top + 8pt）
- **品牌区（垂直居中偏上）**
  - `logoImageView`：`BrandLogo` 资源，80×80，水平居中，`top = safeArea.top + 120`
  - `brandLabel`：文案「国金证券」，单行居中，`top = logo.bottom + 16`
- **按钮区**
  - `quickLoginButton`：「快捷登录」，主按钮，`top = brandLabel.bottom + 48`，左右 margin 24，高 48，圆角 8
  - `phoneLoginButton`：「手机号登录/注册」，次按钮，`top = quickLogin.bottom + 16`，同宽同高，描边无填充
- **协议区（贴底）**
  - 水平 `UIStackView`：checkbox（16×16）+ `agreementLabel`（多行）
  - `bottom = safeArea.bottom - 24`，左右 margin 24

**PhoneLoginViewController（手机号登录页）**

- **导航**：显示系统栏，标题「手机号登录/注册」，左侧系统返回（pop）
- **表单区**（`top = safeArea.top + 32`，左右 24）
  - 行1：`phoneTextField`（placeholder「请输入手机号」，`keyboardType = .phonePad`，最多 11 位数字）+ 底部分隔线 1px `#E5E5E5`
  - 行2：水平布局 — `codeTextField`（「请输入验证码」，6 位数字）+ `sendCodeButton`（「获取验证码」，宽 100，高 32，右对齐同行）
  - 行2 底部分隔线
- **主操作**：`loginButton`「登录」，`top = 表单.bottom + 40`，高 48，圆角 8，全宽 margin 24

### 5.3 关键组件清单

| 组件 | 类型 | 来源 | 用途 |
|------|------|------|------|
| `logoImageView` | UIImageView | Assets `BrandLogo` | AC1 Logo |
| `brandLabel` | UILabel | 新建 | AC1 品牌名 |
| `quickLoginButton` | UIButton `.system` | 新建 | AC3 快捷登录 |
| `phoneLoginButton` | UIButton `.system` | 新建 | AC4 手机号入口 |
| `agreementCheckbox` | UIButton toggle | SF Symbol square / checkmark.square | AC1, AC2 |
| `agreementLabel` | UILabel attributed | 新建，链接色区分协议名 | AC1；点击本期仅 print，不跳转 |
| `phoneTextField` / `codeTextField` | UITextField | 新建 | AC5 输入 |
| `sendCodeButton` | UIButton | 新建 | AC5 发码 + 倒计时 |
| `loginButton` | UIButton | 新建 | AC5 sms-login |
| `Toast` | 静态工具 | 新建 | AC2, AC7 提示 |

### 5.4 状态与交互

| 状态 / 交互点 | 触发 | UI 表现 / 结果 |
|---------------|------|----------------|
| 协议未勾选点登录 | tap 任一登录按钮 | Toast「请先同意用户协议和隐私协议」，不发起请求（AC2） |
| 协议勾选 | tap checkbox | 图标切换；写入 `UserDefaults.agreedToProtocols` |
| 快捷登录请求中 | tap 快捷登录 | 按钮 `isEnabled = false`，结束后恢复 |
| 快捷登录成功 | code 0 | 存 token；Toast「登录成功」（AC3） |
| 快捷登录未绑定 | code 4006 | push 手机号页 |
| 手机号入口 | 协议通过后 tap | push `PhoneLoginViewController`（AC4） |
| 发码成功 | send-sms code 0 | 按钮禁用，文案 `重新发送(60s)` 递减，结束后恢复「获取验证码」（AC5） |
| 登录按钮可用态 | 手机号 11 位且验证码 6 位 | 背景 `#C8102E`；否则 `#E5E5E5` 禁用态 |
| 验证码错误 | sms-login 4003 | Toast「验证码错误，请重新输入」（AC7） |
| 其他 API 错误 | code ≠ 0 | Toast `message`（AC7） |
| 键盘 | 编辑输入框 | `inputAccessoryView` 工具栏「完成」收起键盘 |

### 5.5 关键样式

| 元素 | 样式 | 备注 |
|------|------|------|
| 页面背景 | `#F5F6F8` | 主屏 |
| Logo | 80×80，`scaleAspectFit` | PRD |
| 品牌名 | 24pt Bold，`#1A1A1A`，PingFang SC 或 system bold | 文案「国金证券」 |
| 快捷登录按钮 | 高 48，圆角 8，背景 `#C8102E`，标题白色 16pt Medium | 主按钮 |
| 手机号按钮 | 高 48，圆角 8，背景透明，边框 1pt `#C8102E`，标题 `#C8102E` 16pt | 次按钮 |
| 协议区文字 | 12pt Regular `#666666` | |
| 协议链接片段 | 12pt `#C8102E` 或 `#2B73FF`（与正文区分） | 《用户服务协议》《隐私政策》 |
| 勾选框 | 16×16，未选 `#CCCCCC`，已选 `#C8102E` | |
| 手机号页背景 | `#FFFFFF` | |
| 输入框文字 | 16pt `#1A1A1A`；placeholder `#999999` | |
| 分隔线 | 高 1，`#E5E5E5` | |
| 获取验证码按钮 | 16pt，`#C8102E`；倒计时态 `#999999` 不可点 | |
| 登录按钮 | 同主按钮规格 48×圆角 8 `#C8102E` | |
| Toast | 黑底 75% 透明度，白字 14–16pt，居中 2s 淡出 | |

## 6. 测试策略

| 测试类型 | 覆盖目标 | 关联 AC |
|----------|----------|---------|
| 单元测试 | `MockRouter.match` 六路由键匹配 | AC6 |
| 单元测试 | `UserDefaults+Login` 读写与 `clearLoginSession` | AC3 |
| 手动 / UI 测试 | 主屏布局、协议 Toast、快捷登录存 token | AC1–AC3 |
| 手动 / UI 测试 | push 手机号页、倒计时、sms-login、错误 Toast | AC4–AC7 |

## 10. 风险评估

| 风险 | 等级 | 缓解措施 |
|------|------|----------|
| PRD 与现有 DemoApp 样式不一致需重构 UI | 中 | 以 PRD 色值/尺寸为准统一改约束 |
| `URLProtocol` 未在启动注册导致真网络请求 | 高 | 仅在 `SceneDelegate` 注册一次并文档化 |
| 倒计时 Timer 泄漏 | 中 | `deinit` 中 `invalidate()` |
| UserDefaults 存 token 安全性 | 低 | 本期接受；后续可换 Keychain |
