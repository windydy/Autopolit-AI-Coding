# Task 03: login-page-ui — 实现汇报

## 文件变更

- **新增**: `DemoApp/DemoApp/LoginViewController.swift` — 登录页主视图控制器，纯代码 NSLayoutConstraint 布局

## AC 验收

| AC | 状态 | 证据 |
|----|------|------|
| AC1 | PASS | `view.backgroundColor = .white`；`logoImageView` 120x120 居中 (`centerXAnchor`)；`brandNameLabel` 文字「国金证券财富服务」居中（leading/trailing 24px 配合 `textAlignment = .center`） |
| AC2 | PASS | `quickLoginButton.backgroundColor = UIColor(hex: 0xF93838)`；`setTitleColor(.white)`；`cornerRadius = 50` + `height = 100` → 胶囊形；字号 36pt |
| AC3 | PASS | `phoneLoginButton.backgroundColor = .white`；`layer.borderColor = UIColor(hex: 0xEEEEEE).cgColor` + `layer.borderWidth = 1`；`setTitleColor(UIColor(hex: 0xCCCCCC))`；字号 36pt |
| AC4 | PASS | `agreementCheckboxButton` 初始为 `square`（未勾选）；`agreementCheckboxTapped` 中 `isAgreementChecked.toggle()` 切换 `square` ↔ `checkmark.square` |
| AC5 | PASS | 协议文字 `#87878D` 28pt PingFangSC-Regular；协议链接（《用户服务协议》《隐私政策》）通过 `NSAttributedString` 设为 `#2B73FF` + 下划线 |
| AC6 | PASS | 所有约束基于 `view.safeAreaLayoutGuide`；Logo top 80px；按钮左右 leading/trailing 24px；协议区 bottom safeArea -20px；无固定 top 约束到 safeArea 外的组件 |

## 布局约束总览

```
安全区域
  ├── 返回按钮: top +4, leading +24, 28x28
  ├── Logo:     top +80, 水平居中, 120x120
  ├── 品牌名:   Logo 下方 16px, 左右 24px
  ├── 快捷登录: 品牌名下方 80px, 左右 24px, 高 100px, 圆角 50px
  ├── 手机号登录: 快捷登录下方 24px, 同规格
  └── 协议区:   bottom safeArea -20px, 左右 24px
```

## 已知注意点

- `BrandLogo` Assets 不存在时使用红色圆形占位图，不影响 AC 验收
- 按钮点击仅打印 log / Toast，网络与导航逻辑留给 Task 04
- `PingFangSC-Medium` / `PingFangSC-Regular` 回退为 `systemFont(ofSize:weight:)`（iOS 模拟器可能无苹方字体）

## Quality Review 修复

### CRITICAL: Toast 调用语法错误（已修复）
- 将 `Toast.show(message: "...")` 改为 `Toast.show("...")`，匹配 `static func show(_ message: String)` 签名。
- 涉及 2 处：`quickLoginTapped` 和 `phoneLoginTapped`。

### MAJOR: 协议链接添加 tap gesture（已修复）
- 为 `agreementLabel` 添加 `UITapGestureRecognizer`，空响应 handler `agreementLabelTapped`。
- 保留蓝色+下划线视觉样式（与设计一致），避免"看起来可点击但实际无响应"的 UX 问题。
- 实际页面跳转不在本期范围。
