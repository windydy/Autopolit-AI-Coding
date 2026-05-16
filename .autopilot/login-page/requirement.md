# 需求澄清结论 - login-page

> 本文档不替代 PRD，仅记录「PRD 未明确 / 追问后才确定」的澄清结论。tech-spec 阶段应同时读取本文档与下方「需求来源」中的 PRD。

## 需求来源

- PRD：`./inputs/prd-requirements.md`（主需求源，逐节阅读）
- API：`./inputs/mock-api-login.md`（登录页 Mock API，6 个接口定义）
- Figma：https://www.figma.com/design/bCDRpYY1y1YX147DnSG8Lq/Untitled?node-id=368-714（MCP 不可用，节点无法获取；UI 以 PRD 文字为准）
- 其他素材：N/A

## 实现工程

- 目标仓库 / 目录：`/Users/linxiaopo/Desktop/Autopolit AI Coding/DemoApp/`
- 技术栈：Swift / UIKit（iOS 原生应用，Storyboard + ViewController 架构）
- 代码库相关模块：
  - `DemoApp/ViewController.swift`：当前唯一 VC，登录页逻辑将在此或新建 `LoginViewController` 中实现
  - `DemoApp/AppDelegate.swift` + `SceneDelegate.swift`：应用生命周期入口
  - `DemoApp/Assets.xcassets/`：品牌资源（已有 BrandLogo.png）

## 澄清决策

1. **关联页面范围**：本次仅实现登录页主屏（PRD 1.3 节描述的界面）。手机号登录/注册页、协议详情页、首页均在后续迭代中实现。
2. **快捷登录设备指纹方案**：本期不做设备指纹识别。快捷登录按钮点击后，若协议已勾选，直接走 mock 的 quick-login 接口（传固定 deviceId），或仅占位提示。
3. **Token 本地存储方案**：使用 UserDefaults 存储 token 和 refreshToken（非 Keychain，简化实现）。
4. **Mock API 接入方式**：在工程内实现本地 Mock 拦截器，匹配登录相关接口路径时直接返回 `mock-api-login.md` 中定义的固定 JSON 响应，不依赖远端 mock.example.com 可达。
5. **手机号登录表单**：本次实现完整的手机号登录表单页面。点击「手机号登录/注册」按钮后，协议校验通过则 push 到手机号登录页，输入手机号 + 验证码，调用 sms-login / send-sms mock 接口完成登录。

## 仍存模糊点（移交 tech-spec 决策）

- Mock 拦截器的具体架构（URLSession interceptor / custom networking layer / 第三方库如 Mocker）由 tech-spec 决定
- 登录页新建 `LoginViewController` 还是复用现有 `ViewController` 由 tech-spec 决定
- 手机号登录页是 push 新 VC 还是 present modal 由 tech-spec 决定

## 范围边界（PRD 已述，此处确认）

### 范围内（本迭代要做）

- 登录页主屏 UI（Logo、品牌名、快捷登录按钮、手机号登录按钮、协议勾选）
- 协议勾选校验（未勾选时 Toast 提示）
- 快捷登录流程（协议通过后调用 mock quick-login 接口）
- 手机号登录/注册页（手机号输入、验证码输入、获取验证码倒计时、调用 mock sms-login / send-sms 接口）
- 登录成功后 token 存储（UserDefaults）
- Mock 网络拦截器（覆盖 6 个登录相关接口）

### 范围外（本迭代不做 / 仅占位）

- 设备指纹识别（快捷登录的实际设备绑定逻辑）
- 用户协议/隐私协议详情页（协议链接暂不跳转实际页面）
- 登录后的首页
- token 自动刷新逻辑（refresh-token 接口已定义但本次不实现自动刷新触发）

## 风险与缺失信息

### 关键风险

- Figma MCP 不可用，UI 细节仅依赖 PRD 文字描述。PRD 中已有较详细的尺寸、颜色、字体信息，风险可控。

### 缺失信息（建议补充）

- 无
