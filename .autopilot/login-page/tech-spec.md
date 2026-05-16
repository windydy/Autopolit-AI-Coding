# 技术方案 - login-page

## 1. 需求摘要

为国金证券财富服务 iOS 客户端实现登录页，包含快捷登录（设备指纹占位）和手机号验证码登录两种入口。本次迭代范围限定在登录页主屏 + 手机号登录表单页，不涉及设备指纹实际识别、协议详情页、首页。登录态通过 UserDefaults 存储，网络层使用本地 Mock 拦截器返回固定 JSON 响应。

## 2. 影响模块列表

| 模块 / 文件 | 变更类型 | 关联 AC |
|-------------|----------|---------|
| `DemoApp/SceneDelegate.swift` | 修改 | AC1 |
| `DemoApp/LoginViewController.swift` | 新增 | AC1, AC2, AC3, AC4 |
| `DemoApp/PhoneLoginViewController.swift` | 新增 | AC5, AC6, AC7 |
| `DemoApp/MockURLProtocol.swift` | 新增 | AC1-AC7 |
| `DemoApp/MockRouter.swift` | 新增 | AC1-AC7 |
| `DemoApp/LoginModels.swift` | 新增 | AC1-AC7 |
| `DemoApp/UserDefaults+Login.swift` | 新增 | AC3, AC6 |
| `DemoApp/Toast.swift` | 新增 | AC2, AC4, AC7 |

## 3. 技术方案详情

### 3.1 模块划分

**UI 层**：
- `LoginViewController`：登录页主 VC，负责 Logo/品牌名展示、两个登录按钮渲染、协议勾选校验、快捷登录流程
- `PhoneLoginViewController`：手机号登录页 VC，负责手机号/验证码输入、倒计时逻辑、登录请求

**网络层**：
- `MockURLProtocol`：继承 `URLProtocol`，拦截 `mock.example.com` 域名的请求
- `MockRouter`：单例，定义接口路径 → 响应 JSON 映射表，支持可选延迟模拟

**数据层**：
- `LoginModels`：Codable 数据模型（LoginResponse、LoginData、UserInfo 等）
- `UserDefaults+Login`：UserDefaults 扩展，封装 token、refreshToken、tokenExpiry 的存取

**工具层**：
- `Toast`：简易 Toast 展示工具，用于协议提示、错误消息

### 3.2 数据流

```
SceneDelegate.willConnectTo
  → URLProtocol.registerClass(MockURLProtocol)
  → rootViewController = LoginViewController (embedded in UINavigationController)

LoginViewController.viewDidLoad
  → MockRouter.shared.registerAll()
  → GET /api/user/agreements → 缓存协议标题用于底部链接文字
  → 用户点击快捷登录 → 协议校验
    → 未勾选 → Toast「请先同意用户协议和隐私协议」
    → 已勾选 → POST /api/auth/quick-login
      → code 0 → UserDefaults 存 token → dismiss/跳转首页(占位)
      → code 4006 → push PhoneLoginViewController
  → 用户点击手机号登录 → 协议校验 → push PhoneLoginViewController

PhoneLoginViewController.viewDidLoad
  → 用户点击「获取验证码」 → POST /api/auth/send-sms(phone)
    → 成功 → 启动 60s 倒计时 Timer → 按钮 disabled
  → 用户点击登录 → POST /api/auth/sms-login(phone, smsCode)
    → code 0 → UserDefaults 存 token → dismiss → 后续跳转首页
    → code 4003 → Toast「验证码错误或已过期」
```

### 3.3 关键实现路径（伪代码）

```swift
// MockURLProtocol: 拦截匹配 mock.example.com 的请求
class MockURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool {
        return request.url?.host == "mock.example.com"
    }

    override func startLoading() {
        let route = MockRouter.shared.match(request)
        DispatchQueue.main.asyncAfter(deadline: .now() + route.delay) {
            let response = HTTPURLResponse(...)
            self.client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            self.client?.urlProtocol(self, didLoad: route.jsonData)
            self.client?.urlProtocolDidFinishLoading(self)
        }
    }
}

// MockRouter: 路由映射表
class MockRouter {
    static let shared = MockRouter()
    private var routes: [String: MockResponse] = [:]

    func registerAll() {
        routes["POST /api/auth/quick-login"] = MockResponse(json: ..., delay: 0.5)
        routes["POST /api/auth/sms-login"] = MockResponse(json: ..., delay: 0.5)
        // ... 其他 4 个接口
    }

    func match(_ request: URLRequest) -> MockResponse { ... }
}

// UserDefaults+Login: token 存取
extension UserDefaults {
    var loginToken: String? { get/set }
    var loginRefreshToken: String? { get/set }
    var loginTokenExpiry: Date? { get/set }
    func clearLoginSession() { ... }
}
```

### 3.4 关键决策

| 决策点 | 选定方案 | 理由 |
|--------|----------|------|
| UI 构建方式 | 纯代码 UIKit（NSLayoutConstraint） | 用户确认，不依赖 Storyboard，更灵活 |
| ViewController 组织 | 新建 LoginViewController + PhoneLoginViewController | 用户确认，语义清晰，原有 ViewController 作为模板入口保留 |
| Mock 拦截器位置 | 独立 MockURLProtocol + MockRouter 单例集中管理 | 用户确认，路由集中管理，后续增删接口不影响生命周期文件 |
| Token 存储 | UserDefaults | 用户确认，本期简化实现，不引入 Keychain |
| 设备指纹 | 本期不做，快捷登录传固定 deviceId | 用户确认，ATT 授权复杂度高，延后处理 |

## 4. 接口契约

| 方法 | 路径 | 请求 | 响应 | 错误码 |
|------|------|------|------|--------|
| POST | /api/auth/quick-login | `{ deviceId, agreeProtocols }` | `{ token, refreshToken, expiresIn, isNewUser, user }` | 4006 |
| POST | /api/auth/sms-login | `{ phone, smsCode, agreeProtocols }` | `{ token, refreshToken, expiresIn, isNewUser, user }` | 4003 |
| POST | /api/auth/send-sms | `{ phone }` | `{ smsCode, expiresIn, resendAfter }` | 4004 |
| POST | /api/auth/refresh-token | `{ refreshToken }` | `{ token, refreshToken, expiresIn }` | 4005 |
| POST | /api/auth/logout | Header: Authorization | `{ }` | - |
| GET | /api/user/agreements | 无 | `{ userAgreement, privacyPolicy }` | - |

公共响应结构：`{ code: Int, message: String, data: Object? }`

## 5. UI 实现方案

### 5.1 UI 信息源

| 项目 | 内容 |
|------|------|
| 项目类型 / 框架 | iOS / UIKit（纯代码 NSLayoutConstraint） |
| 设计稿 | PRD 文字描述（Figma MCP 不可用） |
| 设计体系 | 自定义，色值来自 PRD 3.2 节 |

### 5.2 视图结构

**LoginViewController（登录页）**：
- 顶部：隐藏系统导航栏，左上角自定义返回按钮（UIImageView，12×12 图标）
- 中上：Logo（UIImageView，120×120，居中）+ 品牌名 UILabel（「国金证券财富服务」，居中）
- 中部：快捷登录按钮（红色填充）+ 手机号登录按钮（白色描边），垂直排列，间距 24px
- 底部：协议勾选区（checkbox + 协议文字 + 蓝色链接），safeArea 上方

**PhoneLoginViewController（手机号登录页）**：
- 顶部：系统导航栏，标题「手机号登录/注册」，左侧返回按钮
- 主体：手机号输入框 + 验证码输入框（右侧或下方「获取验证码」按钮）
- 底部：登录按钮（红色填充 100px 高）

### 5.3 关键组件清单

| 组件 | 类型 | 来源 | 用途 |
|------|------|------|------|
| LogoImageView | 新增 | 使用 Assets.xcassets 中 BrandLogo | 品牌 Logo 展示 |
| BrandNameLabel | 新增 | UILabel | 品牌名称「国金证券财富服务」 |
| QuickLoginButton | 新增 | UIButton | 快捷登录主按钮 |
| PhoneLoginButton | 新增 | UIButton | 手机号登录次按钮 |
| AgreementCheckbox | 新增 | UIButton (toggle) + UILabel | 协议勾选 + 文字 |
| PhoneTextField | 新增 | UITextField | 手机号输入（.numberPad） |
| CodeTextField | 新增 | UITextField | 验证码输入（.numberPad） |
| SendCodeButton | 新增 | UIButton | 发送验证码 + 倒计时 |
| LoginButton | 新增 | UIButton | 手机号登录主按钮 |
| ToastOverlay | 新增 | UIView + UILabel | 简易 Toast 提示 |

### 5.4 状态与交互

| 状态 / 交互点 | 触发 | UI 表现 / 动效 |
|---------------|------|----------------|
| 初始加载 | viewDidLoad | 协议 checkbox 默认未勾选，登录按钮可点击（但协议校验会拦截） |
| 协议未勾选点击登录 | tap 登录按钮 | Toast「请先同意用户协议和隐私协议」，流程终止 |
| 快捷登录 - 已绑定 | POST quick-login 成功 | 存 token，dismiss 或跳转首页（本期占位 alert） |
| 快捷登录 - 未绑定 | POST quick-login 返回 4006 | push PhoneLoginViewController |
| 获取验证码倒计时 | tap 发送验证码 | 按钮 disabled，文字「重新发送(60s)」，每秒递减，60s 后恢复 |
| 验证码错误 | POST sms-login 返回 4003 | Toast「验证码错误或已过期」 |
| 登录成功 | POST sms-login 成功 | 存 token，dismiss 回登录页，后续跳转首页（占位） |
| 手机号输入校验 | textField textDidChange | 仅允许 11 位数字，非数字字符自动过滤 |
| 键盘处理 | textField becomeFirstResponder | inputAccessoryView 显示「完成」toolbar，dismiss 键盘 |

### 5.5 关键样式

| 元素 | 样式 | 备注 |
|------|------|------|
| 快捷登录按钮 | 背景 `#F93838`，白色文字 36pt，高 100px，圆角 50px | 本次新增 |
| 手机号登录按钮 | 背景 `#FFFFFF`，描边 `#EEEEEE`，文字 `#CCCCCC` 36pt，同规格 | 本次新增 |
| 品牌名称 | PingFang SC Medium，36pt，`#0F0F1B` | 本次新增 |
| 协议文字 | PingFang SC Regular，28pt，`#87878D` | 本次新增 |
| 协议链接 | PingFang SC Regular，28pt，`#2B73FF` | 本次新增 |
| 页面背景 | `#FFFFFF` | 本次新增 |
| 输入框 | 底部 1px 分隔线 `#EEEEEE`，placeholder `#CCCCCC`，文字 `#0F0F1B` 36pt | 本次新增 |

## 6. 测试策略

| 测试类型 | 覆盖目标 | 关联 AC |
|----------|----------|---------|
| 单元测试 | MockRouter 路由匹配逻辑 | AC1-AC7 |
| 单元测试 | UserDefaults+Login token 存取 | AC3, AC6 |
| 单元测试 | PhoneLoginViewController 手机号格式校验 | AC5 |
| 集成测试 | 快捷登录完整流程（协议校验 → mock 请求 → token 存储） | AC1, AC2, AC3 |
| 集成测试 | 手机号登录完整流程（发送验证码 → 倒计时 → 登录 → token 存储） | AC5, AC6, AC7 |

## 10. 风险评估

| 风险 | 等级 | 缓解措施 |
|------|------|----------|
| Figma MCP 不可用，UI 细节仅依赖 PRD 文字 | 低 | PRD 已提供详细尺寸、颜色、字体信息，足够实现 |
| 手机号输入框 .numberPad 无小数点键但可能弹出中文键盘 | 中 | 设置 `keyboardType = .phonePad` + `textField(_:shouldChangeCharactersIn:)` 过滤非数字字符 |
| 倒计时 Timer 在 VC dealloc 时未 invalidate 导致 crash | 中 | `deinit` 中 `timer.invalidate()`，或使用 weak self 的闭包 |
| UserDefaults 存 token 安全性不足 | 低 | 本期简化，后续迭代可迁移至 Keychain |
