# 需求文档 - change-password

> 本文档由 requirement-clarification skill 通过多轮追问从零生成，作为后续 tech-spec 的需求源。

---

## 1. 产品概述

### 1.1 一句话定位

在国金证券财富服务 DemoApp（iOS）中，为已登录用户提供「修改密码」能力，并为未登录用户提供「忘记密码」重置能力。

### 1.2 目标用户与场景

| 用户角色 | 典型场景 | 期望达成 |
| -------- | -------- | -------- |
| 已登录用户 | 登录后进入简易首页，点击「账户安全」修改密码 | 验证旧密码后设置新密码，成功后需重新登录 |
| 未登录用户 | 从登录页进入「忘记密码」 | 手机号 + 重置专用验证码 → 设置新密码 → 回登录页 |

### 1.3 业务价值 / 上线目标

- 补齐登录体系的安全闭环（改密 + 找回）
- Demo 级交付：与现有 Mock 登录体系一致，可端到端演示

---

## 2. 用户故事

- 作为**已登录用户**，我想在登录后的首页点击「账户安全」进入改密页，以便更新登录密码。
- 作为**已登录用户**，我想在改密成功后自动退出并回到登录页，以便用新密码重新登录（安全策略）。
- 作为**未登录用户**，我想在登录页点击「忘记密码」，以便找回账号。
- 作为**未登录用户**，我想通过手机号 + 验证码设置新密码，成功后回到登录页手动登录。
- 作为**开发/测试**，我想用独立 Mock 接口 `send-reset-sms` 区分找回场景与登录验证码。

---

## 3. 功能需求

### 3.1 功能点列表

| ID  | 功能点 | 优先级 | 描述 |
| --- | ------ | ------ | ---- |
| F1  | 已登录修改密码 | P0 | 旧密码 + 新密码 + 确认新密码；成功后清 session、回登录栈 |
| F2  | 忘记密码（未登录重置） | P0 | 手机号 + 重置验证码 + 新密码 + 确认密码 |
| F3  | 入口与导航 | P0 | 登录页「忘记密码」；登录成功后简易首页 +「账户安全」按钮 |
| F4  | Mock 接口 | P0 | `change-password`、`reset-password`、`send-reset-sms` 注册到 MockRouter |
| F5  | 登录成功跳转 | P0 | 快捷/手机号登录成功后进入简易首页（替代仅 pop + Toast） |

### 3.2 关键元素清单

| 元素 | 类型 | 说明 |
| ---- | ---- | ---- |
| 简易首页 | UIViewController | 登录成功后展示，含「账户安全」主按钮 |
| 修改密码页 | UIViewController | F1 表单 |
| 忘记密码页 | UIViewController | F2 表单 |
| 登录页「忘记密码」链接 | UIButton/UILabel | `LoginViewController` 增加入口 |
| 旧/新/确认密码框 | SecureField | F1、F2 |
| 手机号 + 验证码 + 获取验证码 | F2 | 调用 `POST /api/auth/send-reset-sms` |
| 提交按钮、Toast | 与现有 Demo 一致 | 品牌色 `#F93838` |

### 3.3 交互规则

#### F5 + F3：登录后首页 → 账户安全

| 步骤 | 动作 | 结果 |
| ---- | ---- | ---- |
| 1 | 快捷登录或手机号登录成功 | 保存 token，**push 简易首页**（非仅 pop 回上一页） |
| 2 | 点击「账户安全」 | 进入修改密码页（F1） |

#### F1: 已登录修改密码

| 步骤 | 动作 | 结果 |
| ---- | ---- | ---- |
| 1 | 进入修改密码页 | 展示旧密码、新密码、确认新密码、提交 |
| 2 | 填写并提交 | 客户端校验；调用 `POST /api/auth/change-password`（路径以 tech-spec 为准） |
| 3a | 成功 | Toast 成功 → `clearLoginSession()` → 导航回**登录页**（根栈或等价） |
| 3b | 旧密码错误 | Toast/文案提示，**保持登录态** |
| 3c | 未登录误入 | 拦截并跳转登录页 |

#### F2: 忘记密码

| 步骤 | 动作 | 结果 |
| ---- | ---- | ---- |
| 1 | 登录页点击「忘记密码」 | 进入忘记密码页 |
| 2 | 获取验证码 | `POST /api/auth/send-reset-sms`（与登录 send-sms 分离） |
| 3 | 提交重置 | `POST /api/auth/reset-password` |
| 4 | 成功 | Toast → 导航至登录页（用户尚未登录，无需 clear，但统一回登录入口） |

### 3.4 业务逻辑

**密码规则**：

- 长度 6–20 位，须同时包含字母与数字
- 新密码与确认新密码必须一致
- F1：新密码不得与旧密码相同

**登录态**：

- F1 成功：**强制退出**（清除 token / refreshToken / expiry）
- F2 成功：回登录页，由用户重新登录

**实现工程**：

- 目标目录：`DemoApp/`（iOS Swift，UIKit）
- 关联既有模块：`LoginViewController`、`PhoneLoginViewController`、`MockRouter`、`UserDefaults+Login`、`Toast`

---

## 4. 验收标准

- AC1: 快捷登录或手机号登录成功后，进入简易首页，可见「账户安全」入口。
- AC2: 已登录用户完成 F1 且 Mock 成功时，本地 session 被清除，并回到登录页。
- AC3: F1 旧密码错误时，有明确错误提示，且 token 未被清除。
- AC4: 登录页可进入忘记密码页，完成 F2 后回到登录页并可再次登录。
- AC5: 密码不符合 6–20 位或缺少字母/数字时，提交前客户端拦截。
- AC6: 新密码与确认密码不一致时，提交前客户端拦截。
- AC7: `send-reset-sms`、`change-password`、`reset-password` 均在 MockRouter 注册且可被拦截。
- AC8: F2 获取验证码调用的是 `send-reset-sms`，而非登录用的 `send-sms`。

---

## 5. 设计规范

### 5.1 布局

- 基准：与 login-page / DemoApp 登录页一致（iPhone 逻辑宽 750 量级缩放习惯）
- 安全区：与现有登录页一致

### 5.2 色彩

| 用途 | 色值 |
| ---- | ---- |
| 主按钮 | `#F93838` |
| 主文字 | `#0F0F1B` |
| 链接（忘记密码） | `#2B73FF`（与 login-page 链接色一致） |

### 5.3 字体

与 `LoginViewController` 一致：PingFang SC，标题/按钮约 36pt Medium 量级。

### 5.4 关键组件规格

N/A: 无 Figma；复用圆角主按钮（cornerRadius 50）、Toast。

### 5.5 设计稿来源

- Figma：N/A
- Figma MCP：未使用（无链接）

---

## 6. 数据流向

```
登录成功 → HomeViewController（账户安全）
                ↓
         ChangePasswordViewController → POST /api/auth/change-password
                ↓ 成功
         clearLoginSession → LoginViewController（根）

LoginViewController → ForgotPasswordViewController
                ↓ 获取验证码
         POST /api/auth/send-reset-sms
                ↓ 提交
         POST /api/auth/reset-password → 成功 → LoginViewController
```

---

## 7. 接口依赖

### 7.1 接口列表

| 接口 | 方法 | 用途 |
| ---- | ---- | ---- |
| `/api/auth/send-reset-sms` | POST | F2 发送重置验证码（独立 Mock） |
| `/api/auth/reset-password` | POST | F2 提交手机号+验证码+新密码 |
| `/api/auth/change-password` | POST | F1 提交旧密码+新密码（需 Bearer token） |

### 7.2 接口契约来源

- 本需求无外部 API 文档；由 **tech-spec** 定义请求/响应 JSON 与错误码，并建议落盘 `.autopilot/change-password/inputs/mock-api-change-password.md`

### 7.3 错误码（需求层期望，具体编号由 tech-spec 定）

| 场景 | UI 表现 |
| ---- | ------- |
| 旧密码错误 | Toast，保持登录 |
| 验证码错误/过期 | Toast，可重新获取 |
| 密码格式/不一致 | 客户端拦截或服务端 Toast |
| 未授权（F1 无 token） | 跳转登录 |

---

## 8. 异常处理矩阵

| 场景 | 预期表现 |
| ---- | -------- |
| 网络失败 | Toast，可重试 |
| 旧密码错误 | 提示，不清 session |
| 验证码错误 | 提示，允许重发（含倒计时 UX，对齐手机号登录页） |
| 改密/重置成功 | 见 F1/F2 交互规则 |
| 未登录访问 F1 | 跳转登录 |

---

## 9. 历史兼容 / 迁移

- 旧数据：N/A（全新）
- 旧用户：Mock 用户无真实密码库；Mock 层对「旧密码」做固定校验即可（tech-spec 说明）
- 登录成功行为变更：由「pop + Toast」改为「进首页」，属本需求范围（F5）

---

## 10. 非功能需求

| 维度 | 要求 |
| ---- | ---- |
| 性能 | Mock 响应即时，UI 反馈无明显卡顿 |
| 兼容性 | iOS 14+（与 login-page 一致） |
| 安全 | 密码不明文打印日志；改密成功后必须清 session |

---

## 11. 范围边界

### 11.1 范围内

- F1、F2、F3、F4、F5 全部 UI 与 Mock
- 简易首页（仅 Demo 入口，非完整「我的」中心）
- 调整现有登录成功导航

### 11.2 范围外

- 完整设置中心 / TabBar「我的」
- 真实后端、生物识别、多语言
- 修改手机号、注销账号等

---

## 12. 依赖与影响

| 模块 | 影响 |
| ---- | ---- |
| `LoginViewController` | 增加「忘记密码」；登录成功改导航 |
| `PhoneLoginViewController` | 登录成功改导航 |
| `MockRouter` | 新增 3 条路由 |
| 新增 `HomeViewController` | 登录后首页 |
| 新增 `ChangePasswordViewController` | F1 |
| 新增 `ForgotPasswordViewController` | F2 |

---

## 13. 风险与未决问题

### 13.1 已知风险

- 无 Figma，视觉以现有登录页为准，可能与正式设计稿不一致
- Mock「旧密码」需约定测试口令（如 `OldPass1`），需在 tech-spec 与验收说明中写明

### 13.2 未决问题（移交 tech-spec）

- 三条 API 的精确 JSON 字段与错误码编号
- Mock 是否在服务端校验「手机号是否已注册」
- 验证码倒计时秒数是否与 `send-sms` 一致（建议一致：60s）

---

## 澄清决策记录

1. **实现落点**：`DemoApp` 增量开发。
2. **场景范围**：已登录改密 + 未登录忘记密码。
3. **密码规则**：6–20 位，字母+数字。
4. **成功后登录态**：改密/重置成功后均回登录页；F1 须 **清除 token**（强制重新登录）。
5. **已登录入口**：登录成功后 **简易首页 +「账户安全」按钮**（不做完整设置中心）。
6. **重置验证码**：独立接口 **`POST /api/auth/send-reset-sms`**，不复用登录 `send-sms`。

## 仍存模糊点（移交 tech-spec 决策）

- Mock 固定测试账号/旧密码/验证码规则
- `change-password` / `reset-password` 响应体是否复用现有 `{code, message, data}`  envelope
