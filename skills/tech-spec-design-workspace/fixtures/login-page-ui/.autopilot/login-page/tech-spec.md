# 技术方案 - login-page

## 1. 需求摘要

在 DemoApp（Swift / UIKit）中实现国金证券登录主屏与手机号验证码登录页：展示品牌与双登录入口、协议勾选校验、快捷登录（固定 deviceId 走 mock quick-login）、手机号页完整 sms-login / send-sms 流程；Token 存 UserDefaults；6 个登录相关接口由本地 Mock 返回固定 JSON。本期不含协议详情 WebView、首页跳转与真实设备指纹。

## 2. 影响模块列表

| 模块 / 文件 | 变更类型 | 关联 AC |
|-------------|----------|---------|
| `DemoApp/SceneDelegate.swift` | 修改 | AC1, AC6 |
| `DemoApp/ViewController.swift` | 修改 | AC1 |
| `DemoApp/LoginViewController.swift` | 新增 | AC1, AC2, AC3, AC4 |
| `DemoApp/PhoneLoginViewController.swift` | 新增 | AC4, AC5, AC6, AC7 |
| `DemoApp/MockURLProtocol.swift` | 新增 | AC6, AC7 |
| `DemoApp/MockRouter.swift` | 新增 | AC3, AC5, AC6, AC7 |
| `DemoApp/LoginModels.swift` | 新增 | AC3, AC5, AC6 |
| `DemoApp/UserDefaults+Login.swift` | 新增 | AC3 |
| `DemoApp/Toast.swift` | 新增 | AC2, AC7 |
| `DemoApp/Assets.xcassets/BrandLogo.imageset` | 复用 | AC1 |

## 3. 技术方案详情

### 3.1 模块划分

**入口与导航**

- `SceneDelegate`：启动时 `URLProtocol.registerClass(MockURLProtocol.self)`，根控制器为 `UINavigationController(rootViewController: ViewController())`。
- `ViewController`：保留为 Demo 入口页（「进入登录页」），`push` 至 `LoginViewController`，不承载登录 UI 逻辑。

**UI 层**

- `LoginViewController`（新建）：登录主屏——Logo、品牌名、快捷登录 / 手机号登录按钮、协议勾选区；负责协议校验、快捷登录请求、手机号入口导航。
- `PhoneLoginViewController`（新建）：手机号 + 验证码表单、获取验证码（60s 倒计时）、登录提交。

**网络 Mock 层**

- `MockURLProtocol`：继承 `URLProtocol`，拦截 `mock.example.com` 请求，委托 `MockRouter` 返回 JSON。
- `MockRouter`：单例，维护 `METHOD path` → 固定响应体 / 可选延迟映射，覆盖 6 个接口。

**数据与工具**

- `LoginModels`：`Codable` 模型（统一 `APIResponse<T>`、`LoginData`、`UserInfo`、协议结构等）。
- `UserDefaults+Login`：封装 `loginToken`、`loginRefreshToken`、`loginTokenExpiry` 读写与 `clearLoginSession()`。
- `Toast`：主线程展示短时提示（协议未勾选、业务错误码文案）。

### 3.2 数据流

```
App 启动
  SceneDelegate → register MockURLProtocol
  → UINavigationController(ViewController)

ViewController → push LoginViewController

LoginViewController.viewDidLoad
  → GET https://mock.example.com/api/user/agreements（填充协议链接文案）
  → 用户勾选协议 checkbox

快捷登录 tap
  → 未勾选 → Toast「请先同意用户协议和隐私协议」
  → 已勾选 → POST /api/auth/quick-login { deviceId: "device_demo_fixed", agreeProtocols: true }
    → code 0 → UserDefaults 存 token → 占位提示「登录成功」（首页后续迭代）
    → code 4006 → push PhoneLoginViewController

手机号登录 tap
  → 协议校验同上 → push PhoneLoginViewController

PhoneLoginViewController
  → 获取验证码 → POST /api/auth/send-sms { phone }
    → code 0 → 启动 60s 倒计时，按钮 disabled，文案「重新发送(Ns)」
    → code 4004 → Toast message
  → 登录 → POST /api/auth/sms-login { phone, smsCode, agreeProtocols: true }
    → code 0 → 存 token → pop 回上一页 + 占位成功提示
    → code 4003 → Toast「验证码错误或已过期」
```

网络请求统一使用 `URLSession.shared`，Base URL `https://mock.example.com`，由 `MockURLProtocol` 在进程内拦截，不发起真实外网请求。

### 3.3 关键实现路径（伪代码）

```swift
// SceneDelegate
func scene(_ scene: UIScene, willConnectTo ...) {
    URLProtocol.registerClass(MockURLProtocol.self)
    window?.rootViewController = UINavigationController(rootViewController: ViewController())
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
func quickLoginTapped() {
    guard agreementChecked else { Toast.show("请先同意用户协议和隐私协议"); return }
    POST quick-login → decode APIResponse<LoginData>
    switch code {
    case 0: UserDefaults.standard.saveLogin(data); showSuccessPlaceholder()
    case 4006: navigationController?.pushViewController(PhoneLoginViewController(), animated: true)
    default: Toast.show(message)
    }
}

// PhoneLoginViewController — 倒计时
func startCountdown(seconds: Int = 60) {
    sendCodeButton.isEnabled = false
    timer = Timer.scheduledTimer { /* 更新标题，至 0 恢复「获取验证码」 */ }
}
deinit { timer?.invalidate() }
```

### 3.4 关键决策

| 决策点 | 选定方案 | 理由（基于项目约束 / 用户对齐答复） |
|--------|----------|-------------------------------------|
| Mock 架构 | `URLProtocol` + `MockRouter` 集中路由 | 用户 Phase 2 确认；与 `URLSession` 调用方式一致，6 接口增删只改 Router，不侵入 VC |
| 登录主屏 VC | 新建 `LoginViewController` | 用户 Phase 2 确认；`ViewController` 仅作 Demo 入口，职责分离 |
| 手机号页呈现 | `navigationController?.push` | 用户 Phase 2 确认；与主屏同属登录栈，系统返回手势一致 |
| Token 存储 | `UserDefaults` | requirement 澄清：本期简化，不引入 Keychain |
| 设备指纹 | 固定 `deviceId` 字符串 | requirement：不做真实指纹，mock quick-login 可测 |
| UI 构建 | 纯代码 `NSLayoutConstraint` | DemoApp 现有模式；PRD 已给出尺寸与色值，无需 Storyboard |

## 4. 接口契约

Base：`https://mock.example.com`。公共包装：`{ code: Int, message: String, data: T? }`。

| 方法 | 路径 | 请求 | 成功 data | 主要错误码 |
|------|------|------|-----------|------------|
| POST | `/api/auth/quick-login` | `{ deviceId, agreeProtocols }` | token, refreshToken, expiresIn, isNewUser, user | 4006 设备未绑定 |
| POST | `/api/auth/sms-login` | `{ phone, smsCode, agreeProtocols }` | 同上 | 4003 验证码错误 |
| POST | `/api/auth/send-sms` | `{ phone }` | smsCode, expiresIn, resendAfter（Mock 返回固定码） | 4004 发送频繁 |
| POST | `/api/auth/refresh-token` | `{ refreshToken }` | token, refreshToken, expiresIn | 4005 过期 |
| POST | `/api/auth/logout` | Header `Authorization: Bearer <token>` | null | — |
| GET | `/api/user/agreements` | 无 | userAgreement, privacyPolicy 标题与 url | — |

Mock 行为约定（与 `inputs/mock-api-login.md` 一致）：

- 快捷登录默认 `code: 0`；测试未绑定场景可配置返回 `4006`。
- `send-sms` 成功返回 `resendAfter: 60`，客户端据此倒计时。
- 非 0 `code` 时 `Toast` 展示 `message`（AC7）。

## 5. UI 实现方案

### 5.1 UI 信息源

| 项目 | 内容 |
|------|------|
| 项目类型 / 框架 | iOS / UIKit，纯代码 Auto Layout |
| 设计稿 | `inputs/prd-requirements.md` 文字规格（fixture 无 Figma） |
| 设计体系 | 单次需求自定义色值；Logo 使用 `Assets.xcassets/BrandLogo` |

### 5.2 视图结构

**LoginViewController（登录主屏，隐藏系统导航栏）**

- 全屏背景 `#F5F6F8`
- 顶部：Logo `UIImageView` 80×80，顶部距 safeArea 120pt，水平居中
- Logo 下：品牌名 `UILabel`「国金证券」，24pt 粗体 `#1A1A1A`，间距 16pt
- 中部（垂直栈，左右边距 24pt）：「快捷登录」主按钮 → 间距 12pt →「手机号登录/注册」次按钮
- 底部（safeArea 上 24pt）：协议行——16×16 勾选框 + 12pt `#666666` 文案（含可点击协议名，本期点击仅 Toast「协议详情后续迭代」）

**PhoneLoginViewController（系统导航栏显示，标题「手机号登录/注册」，左侧返回）**

- 背景 `#F5F6F8`
- 表单区（左右 24pt，距导航栏下 32pt）：手机号 `UITextField` + 底部分割线 → 验证码行（左侧输入框 + 右侧「获取验证码」按钮，同一行或验证码在上、按钮右对齐）
- 底部：主按钮「登录」，距表单 32pt，左右 24pt

### 5.3 关键组件清单

| 组件 | 类型 | 来源 | 用途 |
|------|------|------|------|
| `logoImageView` | 新增 | `BrandLogo` asset | AC1 Logo |
| `brandLabel` | 新增 | UILabel | AC1 品牌名 |
| `quickLoginButton` | 新增 | UIButton | AC2、AC3 快捷登录 |
| `phoneEntryButton` | 新增 | UIButton | AC4 手机号入口 |
| `agreementCheckbox` | 新增 | UIButton toggle | AC2 协议勾选 |
| `agreementLabel` | 新增 | UILabel / 富文本 | AC1 协议文案 |
| `phoneField` | 新增 | UITextField `.phonePad` | AC5 手机号 |
| `codeField` | 新增 | UITextField `.numberPad` | AC5 验证码 |
| `sendCodeButton` | 新增 | UIButton | AC5 发码与倒计时 |
| `submitLoginButton` | 新增 | UIButton | AC5 sms-login |
| `Toast` | 新增 | UIView 工具 | AC2、AC7 提示 |

### 5.4 状态与交互

| 状态 / 交互点 | 触发 | UI 表现 / 动效 |
|---------------|------|----------------|
| 初始 | `viewDidLoad` | 协议未勾选；主按钮可点但逻辑拦截 |
| 协议未勾选点登录 | tap 任一登录按钮 | Toast「请先同意用户协议和隐私协议」 |
| 勾选协议 | tap checkbox | 图标 square → checkmark.square.fill |
| 快捷登录成功 | quick-login `code==0` | 写 token；Alert/Toast「登录成功」占位 |
| 设备未绑定 | `code==4006` | `push` PhoneLoginViewController |
| 进入手机号页 | 手机号按钮 / 4006 | `push`，导航栏返回 pop |
| 发码成功 | send-sms `code==0` | 按钮 disabled；标题 `重新发送(60s)` 每秒递减 |
| 发码频繁 | `code==4004` | Toast `message` |
| 验证码错误 | sms-login `code==4003` | Toast「验证码错误或已过期」 |
| 登录成功 | sms-login `code==0` | 存 token；`pop` + 成功占位提示 |
| 手机号输入 | `shouldChangeCharactersIn` | 仅保留数字，最多 11 位 |
| 键盘 | field 聚焦 | `inputAccessoryView`「完成」收起键盘 |

### 5.5 关键样式

| 元素 | 样式 | 备注 |
|------|------|------|
| 页面背景 | `#F5F6F8` | PRD |
| Logo | 80×80 pt，`scaleAspectFit` | PRD |
| 品牌名 | 24pt Bold，`#1A1A1A`，PingFang SC / system bold | PRD |
| 快捷登录按钮 | 高 48pt，圆角 8pt，背景 `#C8102E`，标题白色 16pt Medium | PRD 主按钮 |
| 手机号入口按钮 | 高 48pt，圆角 8pt，背景白，描边 1pt `#C8102E`，标题 `#C8102E` 16pt | PRD 次按钮 |
| 协议区 | 字号 12pt `#666666`；勾选框 16×16，未选描边 `#CCCCCC`，选中填充 `#C8102E` | PRD |
| 输入框 | 高 44pt，背景 `#FFFFFF`，圆角 8pt，内边距 12pt，placeholder `#999999` | 手机号页 |
| 获取验证码按钮 | 高 36pt，最小宽 100pt，圆角 6pt，`#C8102E` 底白字；disabled 态 `#CCCCCC` 底 | 与主色一致 |
| 登录按钮 | 同主按钮规格 48pt / 8pt / `#C8102E` | 手机号页底部 |

## 6. 测试策略

| 测试类型 | 覆盖目标 | 关联 AC |
|----------|----------|---------|
| 单元测试 | `MockRouter.match` 六路由命中、404 未注册路径 | AC6 |
| 单元测试 | `UserDefaults+Login` 读写与 `clearLoginSession` | AC3 |
| 单元测试 | 手机号 11 位过滤、倒计时 Timer `deinit` 释放 | AC5 |
| 手动 / UI 测试 | 主屏布局与协议 Toast | AC1, AC2 |
| 手动 / UI 测试 | 快捷登录存 token；4006 push 手机号页 | AC3, AC4 |
| 手动 / UI 测试 | 发码倒计时、sms-login 成功与 4003 Toast | AC5, AC7 |
| 手动 / UI 测试 | 六接口均可被 Mock 命中 | AC6 |

## 10. 风险评估

| 风险 | 等级 | 缓解措施 |
|------|------|----------|
| fixture 无 `mock-api-login.md` 文件，契约以 requirement 引用为准 | 低 | 实现时以仓库 `.autopilot/login-page/inputs/mock-api-login.md` 或同等文档为准，Router 响应与文档逐字段对齐 |
| 倒计时 Timer 未 invalidate | 中 | `viewWillDisappear` / `deinit` 中 `invalidate()` |
| UserDefaults 存 token 安全性不足 | 低 | 与 requirement 一致，后续迭代 Keychain |
| PRD 与 DemoApp 现有实现色值不一致 | 中 | 以 `inputs/prd-requirements.md` 为准重做登录页样式 |
