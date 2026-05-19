# 技术方案 - change-password

## Team 讨论纪要

**Agent-Alpha（架构）** 主张登录成功后 `push` Home 保留导航栈、在 `MockRouter` 内用 handler 闭包做动态校验、改密回登录用 `popToViewController(LoginVC)`。

**Agent-Beta（评审）** 对照 `DemoApp` 现状指出：手机号登录成功后若仅 `push` Home，栈为 `ViewController → Login → PhoneLogin → Home`，系统返回会回到半填写的手机登录页，与 F5「进入首页」不符。

**最终共识**：

- 登录成功 → `setViewControllers([HomeViewController()])` 精简栈
- Home 无返回键（单 VC 栈 + `hidesBackButton`）
- 改密/重置/未登录拦截 → `setViewControllers([LoginViewController()])`（接受丢失 Demo 入口 `ViewController`，冷启动可恢复）
- Mock 动态校验留在 `MockRouter.match`，不引入 `MockAuthService`
- **否决**改密后缓存新密码供 Mock 校验
- `PasswordValidator` **独立文件**；倒计时**复制** PhoneLogin 逻辑，不抽象共享组件

---

## 1. 需求摘要

在国金证券财富服务 DemoApp（iOS / UIKit 纯代码）中交付：

| ID | 能力 | 说明 |
| -- | ---- | ---- |
| F1 | 已登录修改密码 | 旧/新/确认密码 → `change-password` → 成功清 session 回登录 |
| F2 | 忘记密码 | 手机号 + `send-reset-sms` + 重置 → 回登录页 |
| F3 | 入口与导航 | 登录页「忘记密码」；Home「账户安全」 |
| F4 | Mock 三接口 | 注册并支持 body 动态校验 |
| F5 | 登录后进首页 | 替代当前「Toast 停留 / pop 回 Login」 |

网络：`mock.example.com` + `MockURLProtocol` + `MockRouter`。登录态：`UserDefaults+Login`（`clearLoginSession` / `isTokenValid` 已存在）。UI 对齐 `LoginViewController` / `PhoneLoginViewController`。

---

## 2. 影响模块列表

| 模块 / 文件 | 变更类型 | 关联 AC |
| ----------- | -------- | ------- |
| `DemoApp/LoginViewController.swift` | 修改 | AC1, AC4 |
| `DemoApp/PhoneLoginViewController.swift` | 修改 | AC1 |
| `DemoApp/MockRouter.swift` | 修改 | AC2, AC3, AC7, AC8 |
| `DemoApp/LoginModels.swift` | 修改 | AC7 |
| `DemoApp/HomeViewController.swift` | 新增 | AC1 |
| `DemoApp/ChangePasswordViewController.swift` | 新增 | AC2, AC3, AC5, AC6 |
| `DemoApp/ForgotPasswordViewController.swift` | 新增 | AC4, AC5, AC6, AC8 |
| `DemoApp/PasswordValidator.swift` | 新增 | AC5, AC6 |
| `DemoApp/UINavigationController+AuthFlow.swift` | 新增 | AC1, AC2, AC4 |
| `DemoApp.xcodeproj/project.pbxproj` | 修改 | AC1–AC8 |
| `.autopilot/change-password/inputs/mock-api-change-password.md` | 已有 | AC7 |

---

## 3. 架构要点

```
┌─────────────────────────────────────────────────────────┐
│  UI Layer                                                │
│  HomeVC / ChangePasswordVC / ForgotPasswordVC           │
│  LoginVC* / PhoneLoginVC*                               │
└───────────────┬─────────────────────────────────────────┘
                │ URLSession → mock.example.com
┌───────────────▼─────────────────────────────────────────┐
│  MockURLProtocol → MockRouter.match (静态 + 2 条动态)    │
└───────────────┬─────────────────────────────────────────┘
                │
┌───────────────▼─────────────────────────────────────────┐
│  UserDefaults+Login  │  PasswordValidator (共享)         │
└─────────────────────────────────────────────────────────┘
```

- **PasswordValidator**：客户端密码规则（F1/F2 表单 + Mock 二次校验共用）。
- **UINavigationController+AuthFlow**：统一 `replaceWithHomeAfterLogin()` / `resetToLoginScreen()` / `popToLoginIfPresent()`。
- **MockRouter**：表驱动 3 条新路由 + `change-password` / `reset-password` 在 `match` 内解析 body 动态返回。
- **Envelope**：沿用 `{ code, message, data }` + `LoginResponse<T>`。

---

## 4. Beta 对 Alpha 方案的修正与补充

| # | 问题 | 处理 |
| - | ---- | ---- |
| 1 | F1 须校验「确认密码」一致 | 三字段 + `newPassword == confirmPassword` 后才发请求 |
| 2 | F1 登录态门禁 | `viewDidLoad` 使用 `isTokenValid`，无效则 `resetToLoginScreen()` |
| 3 | LoginVC「忘记密码」布局 | 链接置于 `phoneLoginButton` 与 `agreementContainerView` 之间，避免与协议区重叠 |
| 4 | 倒计时 | **复制** `PhoneLoginViewController` 的 60s 倒计时到 `ForgotPasswordViewController`，不抽共享组件 |
| 5 | MockRouter 可读性 | 动态分支内抽取 `decodeJSON` 辅助方法，避免 `match` 膨胀 |

---

## 5. 待评审问题 — 裁决记录

| # | 问题 | 裁决 | 理由 |
| - | ---- | ---- | ---- |
| 1 | 登录成功后 Nav：`push` Home vs `setViewControllers` | **精简为 `[Home]`** | 若 `push` Home 则栈含 PhoneLogin，返回会回到半填表单页 |
| 2 | MockRouter 动态 handler vs `MockAuthService` | **Router 内动态** | Demo 仅 2 个需 body 校验接口，无需新 Service 层 |
| 3 | F1 是否缓存新密码供 Mock 旧密码校验 | **否决** | Mock 固定 `OldPass1`；改密成功清 session |
| 4 | Home 是否隐藏返回键 | **采纳** | 单 VC 栈 + `hidesBackButton = true` |
| 5 | `PasswordValidator` 独立文件 vs `LoginModels` | **独立文件** | DTO 与校验职责分离，便于单测 |

---

## 6. 技术方案详情

### 6.1 模块划分

| 层级 | 类型 | 职责 |
| ---- | ---- | ---- |
| UI | `HomeViewController` | 登录后简易首页：欢迎文案 +「账户安全」 |
| UI | `ChangePasswordViewController` | F1 表单、校验、`change-password` |
| UI | `ForgotPasswordViewController` | F2 表单、`send-reset-sms`、`reset-password` |
| UI | `LoginViewController`（改） | 「忘记密码」链接；快捷登录成功 → 替换为 Home |
| UI | `PhoneLoginViewController`（改） | 登录成功 → 替换为 Home（删除 `pop`） |
| 工具 | `PasswordValidator` | 6–20 位、字母+数字 |
| 工具 | `UINavigationController+AuthFlow` | 导航辅助 |
| 网络 | `MockRouter`（改） | +3 路由；2 条动态校验 |
| 数据 | `LoginModels`（改） | 请求/空响应模型 |

### 6.2 导航流

**当前栈（代码实测）**：`ViewController` → `LoginViewController` →（可选）`PhoneLoginViewController`

```
[冷启动]
SceneDelegate.root = UINavigationController(root: ViewController)
  → tap「进入登录页」→ push LoginVC（nav bar hidden）

[F5 登录成功 — 快捷 / 手机]
保存 token + expiry
  → nav.replaceWithHomeAfterLogin()
     setViewControllers([HomeViewController()], animated: true)
     Home: 显示 nav bar，hidesBackButton = true

[F3 账户安全 → F1]
Home → push ChangePasswordVC
  → viewDidLoad: !isTokenValid → resetToLoginScreen()
  → 成功: Toast → clearLoginSession() → resetToLoginScreen()
  → 4011: Toast，停留，session 保留

[F2 忘记密码]
LoginVC → push ForgotPasswordVC
  → 成功: Toast → popToLoginIfPresent()
     （栈内找 LoginVC；找不到则 resetToLoginScreen）

[改密 / 重置回登录]
resetToLoginScreen():
  setViewControllers([LoginViewController()], animated: true)
  // 丢失 ViewController Demo 入口；冷启动可恢复
```

### 6.3 `UINavigationController+AuthFlow`

```swift
extension UINavigationController {
    /// F5：登录成功，栈仅保留 Home
    func replaceWithHomeAfterLogin() {
        let home = HomeViewController()
        setViewControllers([home], animated: true)
    }

    /// F1 成功 / 未登录拦截 / token 失效
    func resetToLoginScreen() {
        setViewControllers([LoginViewController()], animated: true)
    }

    /// F2 重置成功：回到栈内已有 LoginVC
    func popToLoginIfPresent() {
        if let login = viewControllers.first(where: { $0 is LoginViewController }) {
            popToViewController(login, animated: true)
        } else {
            resetToLoginScreen()
        }
    }
}
```

**登录改动要点**：

- `LoginViewController`：`case 0` 存 token 后调用 `replaceWithHomeAfterLogin()`，删除仅 Toast 停留。
- `PhoneLoginViewController`：`case 0` 将 `popViewController` 改为 `replaceWithHomeAfterLogin()`。

### 6.4 PasswordValidator

```swift
enum PasswordValidator {
    static func validate(_ password: String) -> String? {
        guard (6...20).contains(password.count) else {
            return "密码须为 6-20 位"
        }
        let hasLetter = password.rangeOfCharacter(from: .letters) != nil
        let hasDigit = password.rangeOfCharacter(from: .decimalDigits) != nil
        guard hasLetter && hasDigit else {
            return "密码须同时包含字母和数字"
        }
        return nil
    }
}
```

**F1 提交前客户端校验顺序**：

1. 三字段非空
2. `newPassword == confirmPassword`，否则 Toast「两次输入的密码不一致」
3. `newPassword != oldPassword`，否则 Toast「新密码不能与旧密码相同」
4. `PasswordValidator.validate(newPassword)`
5. 发请求

### 6.5 MockRouter 扩展

**静态注册**（`registerAll`）：

| Key | 响应 |
| --- | ---- |
| `POST /api/auth/send-reset-sms` | 固定成功 JSON（含 `smsCode: "123456"`） |
| `POST /api/auth/reset-password` | 占位（实际走动态） |
| `POST /api/auth/change-password` | 占位（实际走动态） |

**`match` 动态分支**：

```
POST /api/auth/change-password
1. Authorization Bearer 缺失 → 4001
2. oldPassword != "OldPass1" → 4011
3. newPassword == oldPassword → 4008
4. PasswordValidator.validate(newPassword) != nil → 4007
5. else → code 0, data null

POST /api/auth/reset-password
1. phone 非 11 位或非 1 开头 → 4002
2. smsCode != "123456" → 4013
3. PasswordValidator → 4007
4. else → code 0
```

**Demo 测试口令**（与 `mock-api-change-password.md` 一致）：

| 场景 | 值 |
| ---- | -- |
| F1 旧密码 | `OldPass1` |
| F2 验证码 | `123456` |
| F2 手机号 | 任意 11 位 `1` 开头 |

**不缓存**改密后的新密码；重置密码也不改变 F1 的 Mock 旧口令。

### 6.6 LoginModels 新增

```swift
struct EmptyData: Codable {}

struct ChangePasswordRequest: Codable {
    let oldPassword: String
    let newPassword: String
}

struct ResetPasswordRequest: Codable {
    let phone: String
    let smsCode: String
    let newPassword: String
}

struct SendResetSmsRequest: Codable {
    let phone: String
}
```

成功响应：`LoginResponse<EmptyData>`（`data: null`）。

### 6.7 Session

- F1 请求头：`Authorization: Bearer \(UserDefaults.standard.loginToken!)`（`isTokenValid` 已保证存在）。
- F1 成功：`UserDefaults.standard.clearLoginSession()`（不清 `agreedToProtocols`）。
- F2 成功：不调用 `clearLoginSession`（用户本未登录）。

---

## 7. 接口契约

完整 JSON：`.autopilot/change-password/inputs/mock-api-change-password.md`

| 方法 | 路径 | 请求 | 成功 data | 主要错误码 |
| ---- | ---- | ---- | --------- | ---------- |
| POST | `/api/auth/send-reset-sms` | `{ phone }` | `{ smsCode, expiresIn, resendAfter }` | 4002, 4004 |
| POST | `/api/auth/reset-password` | `{ phone, smsCode, newPassword }` | `null` | 4002, 4007, 4013 |
| POST | `/api/auth/change-password` | Header `Authorization: Bearer <token>`；Body `{ oldPassword, newPassword }` | `null` | 4001, 4007, 4008, 4011 |

**客户端 URL**：`https://mock.example.com/api/auth/...`

---

## 8. UI 实现方案

### 8.1 信息源

| 项目 | 内容 |
| ---- | ---- |
| 框架 | iOS 14+ / UIKit / 纯代码 `NSLayoutConstraint` |
| 设计稿 | 无；复用 Login / PhoneLogin 视觉 |
| 色值 | 主按钮 `#F93838`、链接 `#2B73FF`、文字 `#0F0F1B`、分隔 `#EEEEEE` |

### 8.2 视图结构

**HomeViewController**

- Nav 标题「首页」；`hidesBackButton = true`
- 居中欢迎 UILabel（如「登录成功，欢迎使用」）
- 主按钮「账户安全」→ `push ChangePasswordViewController`

**ChangePasswordViewController**

- 标题「修改密码」；系统返回 → Home
- 旧密码 / 新密码 / 确认新密码（`secureTextEntry`）+ 底部分隔线
- 「确认修改」主按钮

**ForgotPasswordViewController**

- 标题「忘记密码」
- 布局同 `PhoneLoginViewController` 上半（手机号 + 获取验证码）+ 新密码 + 确认新密码 +「确认重置」
- 获取验证码 URL：**必须** `POST /api/auth/send-reset-sms`（AC8）

**LoginViewController（增量）**

- `forgotPasswordButton`：「忘记密码」，`#2B73FF` 28pt，位于 `phoneLoginButton` 下方、`agreementContainerView` 上方
- 约束：与 phone 按钮间距 16pt，与协议区间距 ≥ 24pt

### 8.3 状态与交互

| 交互 | 表现 |
| ---- | ---- |
| 进入改密 | `!isTokenValid` → 立即 `resetToLoginScreen()` |
| 改密提交 | loading 禁用按钮；失败恢复 |
| 改密成功 code 0 | Toast「密码修改成功，请重新登录」→ clear → `resetToLoginScreen()` |
| 旧密码错误 4011 | Toast「旧密码错误」，保留 session |
| 4001 | `resetToLoginScreen()` |
| 重置验证码 | 11 位手机号校验 → POST → 60s 倒计时（文案同 PhoneLogin） |
| 重置成功 | Toast「密码重置成功」→ `popToLoginIfPresent()` |
| 4013 | Toast「验证码错误或已过期」 |
| 网络错误 | Toast「网络请求失败: …」，可重试 |
| 客户端校验失败 | Toast 展示 Validator 或「两次输入的密码不一致」 |

### 8.4 样式

| 元素 | 样式 |
| ---- | ---- |
| 主按钮 | 背景 `#F93838`，白字 PingFang Medium 36pt，高 100，圆角 50 |
| 获取验证码 | 背景 `#2B73FF`，白字 28pt，圆角 8 |
| 忘记密码链接 | `#2B73FF` 28pt |
| 输入框 | Regular 36pt `#0F0F1B`，placeholder `#CCCCCC` |

---

## 9. 实现顺序

| 步骤 | 内容 | 验证 |
| ---- | ---- | ---- |
| 1 | `PasswordValidator` + 单元测试 | AC5 |
| 2 | `LoginModels` 新类型 | 编译 |
| 3 | `MockRouter` 三路由 + 动态分支 + 单测 | AC7 |
| 4 | `UINavigationController+AuthFlow` | — |
| 5 | `HomeViewController` | AC1 布局 |
| 6 | 改 `LoginVC` / `PhoneLoginVC` 导航 + 忘记密码入口 | AC1, AC4 入口 |
| 7 | `ChangePasswordViewController` | AC2, AC3, AC5, AC6 |
| 8 | `ForgotPasswordViewController` | AC4, AC8 |
| 9 | `pbxproj` 注册新文件 | 编译运行 |
| 10 | 手动走查 AC1–AC8 | 验收 |

---

## 10. 测试策略

| 类型 | 覆盖 | AC |
| ---- | ---- | -- |
| 单元 | `PasswordValidator` 边界（5/21 位、纯数字、纯字母、合法） | AC5 |
| 单元 | Mock `change-password`：无 token→4001、错旧密→4011、合法→0 | AC2,3,7 |
| 单元 | Mock `send-reset-sms` 命中且 `smsCode==123456` | AC7,8 |
| 单元 | Mock `reset-password`：错验证码→4013 | AC4,8 |
| 手动 | 快捷登录 → Home → 改密 → 回登录 | AC1,2 |
| 手动 | 手机登录 → Home（确认不回到 PhoneLogin） | AC1, F5 |
| 手动 | 忘记密码完整流 + URL 为 send-reset-sms | AC4,8 |
| 手动 | 确认密码不一致客户端拦截 | AC6 |
| 手动 | 断网 Toast 可重试 | requirement §8 |

---

## 11. AC 映射

| AC | 验证方式 |
| -- | -------- |
| AC1 | 快捷/手机登录 → `replaceWithHomeAfterLogin` → 见「账户安全」 |
| AC2 | 改密成功 → `clearLoginSession` + `resetToLoginScreen` |
| AC3 | Mock 旧密错误 → Toast，token 仍在 |
| AC4 | Login「忘记密码」→ 重置成功 → 回 Login |
| AC5 | `PasswordValidator` 单测 + 提交前拦截 |
| AC6 | 确认密码不一致 Toast |
| AC7 | 三接口 MockRouter 注册 + 单测 |
| AC8 | ForgotPassword 请求路径为 `send-reset-sms` |

---

## 12. 回滚方案

纯客户端增量。回滚：还原 `LoginViewController` / `PhoneLoginViewController` 导航；删除新增 VC、`PasswordValidator`、AuthFlow 扩展、Mock 路由；还原 `pbxproj`。`UserDefaults` 无 schema 变更。

---

## 13. 风险评估

| 风险 | 等级 | 缓解 |
| ---- | ---- | ---- |
| `resetToLoginScreen` / `replaceWithHomeAfterLogin` 丢失 `ViewController` Demo 入口 | 低 | 改密/登录演示终点本为 Login/Home；需 Demo 入口则冷启动 |
| Mock 动态分支与静态表冲突 | 中 | 仅 2 path 走动态；`match` 内 early return |
| 密码明文 NSLog | 中 | Code review 禁止打印 password 字段 |
| LoginVC 新增控件挤压协议区 | 低 | 约束间距；真机走查 |

---

## 14. 关键决策汇总

| 决策点 | 最终方案 |
| ------ | -------- |
| 登录成功导航 | `setViewControllers([HomeViewController()])` |
| 改密/失效回登录 | `setViewControllers([LoginViewController()])` |
| Mock 动态校验 | `MockRouter.match` 内解析 body，无 `MockAuthService` |
| Mock 旧密码 | 固定 `OldPass1`，不缓存新密码 |
| Home 返回键 | 单 VC 栈 + `hidesBackButton = true` |
| PasswordValidator | 独立 `PasswordValidator.swift` |
| 倒计时 | 复制 PhoneLogin 60s 逻辑，不抽象 |
| 响应格式 | `{ code, message, data }` + `LoginResponse<T>` |

---

*由 Agent-Alpha（架构起草）与 Agent-Beta（评审定稿）协作产出，未使用项目 skill / agent prompt / tech-spec 模板。*
