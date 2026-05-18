# 需求澄清结论 - login-page

## 需求来源

- PRD：`./inputs/prd-requirements.md`
- API：`./inputs/mock-api-login.md`

## 实现工程

- 目标目录：同仓库 `DemoApp/`（Swift / UIKit）
- 模块：ViewController、AppDelegate、SceneDelegate、Assets

## 澄清决策

1. 本次仅登录主屏 + 手机号登录页；协议详情、首页后续迭代。
2. 快捷登录不做设备指纹，走 mock quick-login（固定 deviceId）。
3. Token 存 UserDefaults。
4. 本地 Mock 拦截器返回固定 JSON，不依赖远端。
5. 手机号登录页完整实现（push 新页，sms-login / send-sms）。

## 仍存模糊点（移交 tech-spec）

- Mock 架构：URLSession URLProtocol vs 自定义层
- LoginViewController 新建还是复用 ViewController
- 手机号页 push 还是 present modal

## 验收标准（AC）

| ID | 描述 |
|----|------|
| AC1 | 登录主屏展示 Logo、品牌、双按钮、协议勾选 |
| AC2 | 未勾选协议 Toast 提示 |
| AC3 | 快捷登录成功存 token |
| AC4 | 手机号入口协议校验后进入表单页 |
| AC5 | 验证码倒计时与 sms-login |
| AC6 | Mock 覆盖 6 个登录接口 |
| AC7 | 错误码 Toast 展示 |
