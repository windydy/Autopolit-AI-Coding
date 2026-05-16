# 任务拆分计划 - login-page

## 整体摘要
为国金证券财富服务 iOS 客户端实现登录页（快捷登录 + 手机号登录表单），采用纯代码 UIKit 布局，本地 Mock 网络拦截器，UserDefaults 存储登录态。

## 总览
- 任务总数：6
- 总预估工时：4 天
- 依赖关系：见下方任务表 `dependencies` 字段

## 任务列表

### Task 01 - 实现数据模型与工具类

- **slug**: `01-models-and-utils`
- **description**: 新建 `LoginModels.swift` 定义 Codable 数据模型（LoginResponse、LoginData、UserInfo、AgreementData），新建 `UserDefaults+Login.swift` 封装 token/refreshToken/tokenExpiry 的存取和 clearLoginSession 方法，新建 `Toast.swift` 实现简易 Toast 提示工具（show(message: String) 方法，自动 2s 后消失）。
- **acceptance_criteria**:
  - AC1: LoginResponse 可正确解码 mock-api-login.md 中所有响应格式
  - AC2: UserDefaults.loginToken 存取后值一致
  - AC3: UserDefaults.clearLoginSession() 清除所有登录相关 key
  - AC4: Toast.show("test") 在 view 上显示提示文字，2s 后自动消失
- **estimated_effort**: 0.5 天
- **dependencies**: []
- **关联 spec 章节**: tech-spec.md 第 3.1 节（数据层、工具层）
- **关联 AC**: AC3, AC6

### Task 02 - 实现 Mock 网络拦截器

- **slug**: `02-mock-interceptor`
- **description**: 新建 `MockRouter.swift` 单例，定义 6 个接口的路由映射（路径 + 方法 → JSON 响应），支持可选延迟模拟。新建 `MockURLProtocol.swift` 继承 URLProtocol，拦截 `mock.example.com` 域名请求并根据 MockRouter 路由表返回响应。
- **acceptance_criteria**:
  - AC1: 向 `https://mock.example.com/api/auth/quick-login` 发送 POST 请求返回预定义的 quick-login JSON
  - AC2: 向 `https://mock.example.com/api/auth/send-sms` 发送 POST 请求返回 send-sms JSON（含 smsCode: "123456"）
  - AC3: 向 `https://mock.example.com/api/user/agreements` 发送 GET 请求返回 agreements JSON
  - AC4: 向非 mock 域名（如 `https://api.example.com`）发送请求不被拦截
  - AC5: MockRouter.match() 正确区分 POST/GET 方法
- **estimated_effort**: 1 天
- **dependencies**: [1]
- **关联 spec 章节**: tech-spec.md 第 3.1 节（网络层）、第 3.3 节、第 4 节
- **关联 AC**: AC1-AC7

### Task 03 - 实现登录页主界面

- **slug**: `03-login-page-ui`
- **description**: 新建 `LoginViewController.swift`，纯代码 NSLayoutConstraint 布局：Logo、品牌名、快捷登录按钮（红色填充）、手机号登录按钮（白色描边）、协议勾选区（checkbox + 文字 + 蓝色链接）。隐藏系统导航栏，自定义左上角返回按钮。所有颜色、字体、尺寸严格遵循 tech-spec.md 第 5.5 节。
- **acceptance_criteria**:
  - AC1: 页面背景白色，Logo 居中 120×120，品牌名「国金证券财富服务」居中下方
  - AC2: 快捷登录按钮为红色 `#F93838` 填充胶囊形，白色文字 36pt
  - AC3: 手机号登录按钮为白色背景 + 灰色 `#EEEEEE` 描边 + 灰色 `#CCCCCC` 文字
  - AC4: 协议 checkbox 默认未勾选，可点击切换状态
  - AC5: 协议文字和链接颜色分别为 `#87878D` 和 `#2B73FF`，28pt
  - AC6: 所有控件在 iPhone 安全区域内正确布局，无重叠
- **estimated_effort**: 1 天
- **dependencies**: []
- **关联 spec 章节**: tech-spec.md 第 5 节（UI 实现方案）
- **关联 AC**: AC1, AC4

### Task 04 - 实现登录页交互逻辑

- **slug**: `04-login-interactions`
- **description**: 在 `LoginViewController` 中添加协议校验逻辑（未勾选时 Toast 提示）、快捷登录网络请求（调用 POST /api/auth/quick-login，处理 code 0 和 code 4006 两种分支）、手机号登录按钮 push PhoneLoginViewController（Task 05 创建，本期先用空占位 VC）。viewDidLoad 中注册 MockURLProtocol + 调用 GET /api/user/agreements。SceneDelegate 中设置 LoginViewController 为根 VC。
- **acceptance_criteria**:
  - AC1: 协议未勾选时点击快捷登录按钮弹出 Toast「请先同意用户协议和隐私协议」
  - AC2: 协议已勾选时点击快捷登录按钮发起 POST /api/auth/quick-login 请求
  - AC3: 快捷登录成功（code 0）后 token 存入 UserDefaults
  - AC4: 快捷登录返回 4006 时 push 到 PhoneLoginViewController（占位页）
  - AC5: SceneDelegate 启动时根 VC 为 LoginViewController（嵌入 UINavigationController）
- **estimated_effort**: 1 天
- **dependencies**: [1, 2, 3]
- **关联 spec 章节**: tech-spec.md 第 3.2 节（数据流）、第 3.3 节、第 5.4 节
- **关联 AC**: AC1, AC2, AC3

### Task 05 - 实现手机号登录页

- **slug**: `05-phone-login-page`
- **description**: 新建 `PhoneLoginViewController.swift`，纯代码布局：手机号输入框（.phonePad 键盘 + 数字过滤）、验证码输入框、发送验证码按钮（60s 倒计时 Timer）、登录按钮（红色填充）。实现发送验证码（POST /api/auth/send-sms）、登录（POST /api/auth/sms-login）请求，登录成功后存 token 并 dismiss。
- **acceptance_criteria**:
  - AC1: 手机号输入框仅接受数字，超过 11 位时自动截断
  - AC2: 点击「获取验证码」发起 POST /api/auth/send-sms，成功后按钮 disabled + 60s 倒计时
  - AC3: 倒计时期间按钮文字显示「重新发送(Ns)」，每秒递减，60s 后恢复 enabled
  - AC4: 输入 11 位手机号 + 6 位验证码后登录按钮可点击
  - AC5: 点击登录发起 POST /api/auth/sms-login，成功则存 token 并 dismiss
  - AC6: 验证码错误（code 4003）时弹出 Toast 提示
  - AC7: deinit 中 invalidate Timer，无内存泄漏
- **estimated_effort**: 1 天
- **dependencies**: [1, 2, 4]
- **关联 spec 章节**: tech-spec.md 第 3.2 节、第 3.3 节、第 5.2-5.5 节
- **关联 AC**: AC5, AC6, AC7

### Task 06 - 集成测试与修复

- **slug**: `06-integration-tests`
- **description**: 编写并执行端到端集成测试：完整快捷登录流程（协议校验 → mock 请求 → token 存储）、完整手机号登录流程（发送验证码 → 倒计时 → 登录 → token 存储）、Mock 拦截器全接口覆盖测试。修复发现的所有问题。
- **acceptance_criteria**:
  - AC1: 快捷登录完整流程可通过模拟器手动验证
  - AC2: 手机号登录完整流程可通过模拟器手动验证（含倒计时）
  - AC3: Mock 拦截器覆盖 tech-spec.md 第 4 节全部 6 个接口
  - AC4: 编译无 warning
  - AC5: 无崩溃（deinit、Timer、网络请求生命周期正确）
- **estimated_effort**: 0.5 天
- **dependencies**: [2, 4, 5]
- **关联 spec 章节**: tech-spec.md 第 6 节（测试策略）
- **关联 AC**: AC1-AC7

## 自验记录

- [x] 每个 tech-spec.md 章节都有对应任务覆盖？是的，3.1→T01/T02，3.2→T04/T05，3.3→T02/T04/T05，4→T02/T06，5→T03/T04/T05，6→T06
- [x] 每个任务的 acceptance_criteria 都可测试？是的，每条 AC 均可通过代码运行或模拟器手动验证
- [x] 依赖顺序正确（任务 N 的依赖都 < N）？是的，验证通过
- [x] 是否覆盖测试任务（若 spec 含测试策略）？是的，Task 06 覆盖集成测试
- [x] 任务粒度都在 0.5-2 天内？是的，0.5-1 天/任务
- [x] 没有超出 spec 的"增强"任务？是的，所有任务均来自 spec 定义
