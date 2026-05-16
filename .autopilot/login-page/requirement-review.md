# Requirement Review - login-page

## 逐条 AC 验收

| # | 需求描述 | 结论 | 证据 |
|---|----------|------|------|
| AC1 | 登录页主屏 UI（Logo、品牌名、快捷登录按钮、手机号登录按钮、协议勾选） | PASS | `LoginViewController.swift`: logoImageView (L24-44, 120x120 居中, Assets 回退占位), brandNameLabel (L46-54, "国金证券财富服务" 居中), quickLoginButton (L56-66, 红色胶囊形 100px 高), phoneLoginButton (L68-80, 白色描边胶囊形), agreementCheckboxButton + agreementLabel (L82-109, checkbox + 协议文字 UIStackView)。布局约束全部基于 safeAreaLayoutGuide (L152-196)。 |
| AC2 | 协议勾选校验（未勾选时 Toast 提示） | PASS | `LoginViewController.swift`: quickLoginTapped (L220-223) 和 phoneLoginTapped (L289-292) 均先检查 `isAgreementChecked`，未勾选时调用 `Toast.show("请先同意用户协议和隐私协议")` 并 return。Toast 实现在 `Toast.swift` L13-67，2 秒自动消失。 |
| AC3 | 快捷登录流程（协议通过后调用 mock quick-login 接口） | PASS | `LoginViewController.swift` L219-286: quickLoginTapped 协议校验通过后构造 POST `https://mock.example.com/api/auth/quick-login`，decode `LoginResponse<LoginData>`。code 0 时保存 token 到 UserDefaults (L260-266) + Toast "登录成功" (L267)；code 4006 时 push PhoneLoginViewController (L273-274)。Mock 拦截由 `MockURLProtocol.swift` (L25-27 canInit 匹配 host) + `MockRouter.swift` (L42 quick-login 路由) 完成。 |
| AC4 | 手机号登录/注册页（手机号输入、验证码输入、获取验证码倒计时、调用 mock sms-login / send-sms 接口） | PASS | `PhoneLoginViewController.swift`: phoneTextField (L16-26, phonePad 键盘, 限 11 位数字), codeTextField (L35-45, numberPad 键盘, 限 6 位数字), sendCodeButton (L54-64)。sendCodeButtonTapped (L186-248) POST `/api/auth/send-sms`，成功后 startCountdown(60) (L339-356)，倒计时期间按钮禁用 + 标题显示 "重新发送(Ns)"。loginButtonTapped (L250-335) 检查协议 + 输入校验后 POST `/api/auth/sms-login`，成功保存 token + popViewController。 |
| AC5 | 登录成功后 token 存储（UserDefaults） | PASS | `LoginViewController.swift` L261: `UserDefaults.standard.loginToken = token`；`PhoneLoginViewController.swift` L311: `UserDefaults.standard.loginToken = token`。存储由 `UserDefaults+Login.swift` L21-24 `loginToken` property (key: "login.token") 实现。同时保存 refreshToken (L262/L312) 和 tokenExpiry (L263-265/L313-315)。clearLoginSession() (L50-54) 可清除全部三个 key。 |
| AC6 | Mock 网络拦截器（覆盖 6 个登录相关接口） | PASS | `MockURLProtocol.swift` L25-27: `canInit(with:)` 匹配 `mock.example.com` host。`MockRouter.swift` L39-58: `registerAll()` 注册 6 条路由：POST /api/auth/quick-login (L42), POST /api/auth/sms-login (L45), POST /api/auth/send-sms (L48), POST /api/auth/refresh-token (L51), POST /api/auth/logout (L54), GET /api/user/agreements (L57)。`SceneDelegate.swift` L19: `MockURLProtocol.register()` 在应用启动时注册。未匹配路由返回 404 JSON (L37-52)。 |
| AC7 | PRD 2.3.2 节登录态管理：token 有效期 7 天（expiresIn: 604800） | PASS | `MockRouter.swift` L77: quick-login mock JSON 中 `"expiresIn":604800`；L87: sms-login mock JSON 中 `"expiresIn":604800`；L108: refresh-token mock JSON 中 `"expiresIn":604800`。LoginViewController L263-265 和 PhoneLoginViewController L313-315 使用 `Date().addingTimeInterval(Double(expiresIn))` 计算过期时间写入 UserDefaults。`UserDefaults+Login.swift` L43-47 `isTokenValid` 检查 token 非空且未过期。 |
| AC8 | PRD 4.2 兼容性：适配 iPhone 刘海屏安全区域 | PASS | `LoginViewController.swift` L153: `let safeArea = view.safeAreaLayoutGuide`，所有约束基于 safeArea：backButton top +4 (L157), logo top +80 (L163), agreementContainer bottom -20 (L186)。`PhoneLoginViewController.swift` L130: `let safeArea = view.safeAreaLayoutGuide`，phoneTextField top +40 (L138)。无任何组件约束到 safeArea 以外的区域。 |

## 范围外项目检查

| 范围外项目 | 是否被错误实现 | 结论 |
|------------|----------------|------|
| 设备指纹识别 | 未实现。快捷登录直接传固定 URL 到 mock 接口，无任何设备指纹采集逻辑 | PASS |
| 协议详情页 | 未实现。agreementLabelTapped (LoginViewController.swift L309-311) 仅 print log，注释明确 "navigation out of scope" | PASS |
| 登录后首页 | 未实现。登录成功后仅 Toast "登录成功" + popViewController，无首页跳转逻辑 | PASS |
| token 自动刷新 | 未实现。refresh-token 路由已注册 (MockRouter.swift L51) 但无自动刷新触发逻辑 | PASS |

**备注**：`PhoneLoginPlaceholderViewController.swift` 为 Task 04 遗留文件，Task 05 已替换为完整的 `PhoneLoginViewController`。该文件不再被任何代码引用，属于无用孤儿文件，建议在后续 PR 中清理。不影响 AC 验收。

## 澄清决策落实检查

| 决策 | 结论 | 证据 |
|------|------|------|
| 仅实现登录页主屏 | PASS | LoginViewController.swift 完整实现主屏 UI + 交互，无额外页面功能 |
| 设备指纹本期不做 | PASS | 快捷登录无设备指纹采集代码，直接传固定 URL |
| Token 存 UserDefaults | PASS | UserDefaults+Login.swift 使用 `login.token` / `login.refreshToken` / `login.tokenExpiry` 三个 key |
| Mock 用本地拦截器 | PASS | MockURLProtocol.swift + MockRouter.swift 本地拦截 `mock.example.com` 请求，不依赖远端 |
| 手机号登录页完整实现 | PASS | PhoneLoginViewController.swift 实现完整输入表单 + 验证码倒计时 + sms-login/send-sms mock 调用 |

## 结论

- 总体结论：**APPROVED**
- PASS: 8 条
- FAIL: 0 条
- PARTIAL: 0 条
