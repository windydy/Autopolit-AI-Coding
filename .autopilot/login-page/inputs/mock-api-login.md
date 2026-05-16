# 登录页 Mock API 文档

> 对应 PRD：docs/figma-design/prd-requirements.md  
> 生成时间：2026-04-13

---

## 接口总览

| 序号 | 接口 | 方法 | 用途 |
|------|------|------|------|
| 1 | `/api/auth/quick-login` | POST | 快捷登录（设备指纹识别） |
| 2 | `/api/auth/sms-login` | POST | 手机号验证码登录/注册 |
| 3 | `/api/auth/send-sms` | POST | 发送短信验证码 |
| 4 | `/api/auth/refresh-token` | POST | 刷新登录态 |
| 5 | `/api/auth/logout` | POST | 退出登录 |
| 6 | `/api/user/agreements` | GET | 获取用户协议/隐私协议 |

---

## 1. 快捷登录

```
POST /api/auth/quick-login
```

### 请求参数

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| deviceId | string | 是 | 设备指纹 ID |
| agreeProtocols | boolean | 是 | 是否同意协议 |

### 请求示例

```json
{
  "deviceId": "device_x1y2z3a4b5c6",
  "agreeProtocols": true
}
```

### 响应（成功 - 已绑定用户）

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "refreshToken": "rt_x1y2z3",
    "expiresIn": 604800,
    "isNewUser": false,
    "user": {
      "userId": "1000002",
      "nickname": "国金用户",
      "avatar": "",
      "phoneBound": true,
      "phone": "138****8888"
    }
  }
}
```

### 响应（设备未绑定）

```json
{
  "code": 4006,
  "message": "设备未绑定账号，请使用手机号登录",
  "data": {
    "needPhoneLogin": true
  }
}
```

---

## 2. 手机号验证码登录/注册

```
POST /api/auth/sms-login
```

### 请求参数

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| phone | string | 是 | 手机号（11位） |
| smsCode | string | 是 | 短信验证码（6位） |
| agreeProtocols | boolean | 是 | 是否同意协议 |

### 请求示例

```json
{
  "phone": "13812348888",
  "smsCode": "123456",
  "agreeProtocols": true
}
```

### 响应（成功）

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "refreshToken": "rt_x1y2z3",
    "expiresIn": 604800,
    "isNewUser": false,
    "user": {
      "userId": "1000002",
      "nickname": "国金用户",
      "avatar": "",
      "phoneBound": true,
      "phone": "138****8888"
    }
  }
}
```

### 响应（验证码错误）

```json
{
  "code": 4003,
  "message": "验证码错误或已过期",
  "data": null
}
```

---

## 3. 发送短信验证码

```
POST /api/auth/send-sms
```

### 请求参数

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| phone | string | 是 | 手机号 |

### 请求示例

```json
{
  "phone": "13812348888"
}
```

### 响应（成功）

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "smsCode": "123456",
    "expiresIn": 300,
    "resendAfter": 60
  }
}
```

> 注：`smsCode` 仅 Mock 环境返回，生产环境不返回。

### 响应（频繁发送）

```json
{
  "code": 4004,
  "message": "发送过于频繁，请 60 秒后重试",
  "data": {
    "resendAfter": 45
  }
}
```

---

## 4. 刷新登录态

```
POST /api/auth/refresh-token
```

### 请求参数

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| refreshToken | string | 是 | 刷新 token |

### 请求示例

```json
{
  "refreshToken": "rt_a1b2c3d4e5f6g7h8"
}
```

### 响应（成功）

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.new...",
    "refreshToken": "rt_newtoken123",
    "expiresIn": 604800
  }
}
```

### 响应（refreshToken 过期）

```json
{
  "code": 4005,
  "message": "登录态已过期，请重新登录",
  "data": null
}
```

---

## 5. 退出登录

```
POST /api/auth/logout
```

### 请求参数

无需 body 参数（从 Header 的 Authorization 获取 token）

### 响应（成功）

```json
{
  "code": 0,
  "message": "success",
  "data": null
}
```

---

## 6. 获取用户协议/隐私协议

```
GET /api/user/agreements
```

### 请求参数

无

### 响应（成功）

```json
{
  "code": 0,
  "message": "success",
  "data": {
    "userAgreement": {
      "title": "国金证券财富服务用户协议",
      "url": "https://mock.example.com/agreement/user.html",
      "version": "v2.1",
      "updateTime": "2026-03-01T00:00:00Z"
    },
    "privacyPolicy": {
      "title": "隐私协议",
      "url": "https://mock.example.com/agreement/privacy.html",
      "version": "v1.5",
      "updateTime": "2026-03-01T00:00:00Z"
    }
  }
}
```

---

## 公共响应结构

所有接口统一返回格式：

```json
{
  "code": 0,
  "message": "success",
  "data": {}
}
```

| 字段 | 类型 | 说明 |
|------|------|------|
| code | number | 0=成功，非0=错误码 |
| message | string | 提示信息 |
| data | object/null | 业务数据 |

---

## 错误码汇总

| 错误码 | 说明 |
|--------|------|
| 0 | 成功 |
| 4001 | 协议未同意 |
| 4003 | 验证码错误或过期 |
| 4004 | 短信发送过于频繁 |
| 4005 | refresh token 过期 |
| 4006 | 设备未绑定账号 |
| 5000 | 服务器内部错误 |

---

## Mock 数据说明

- 所有接口基于 `mock.example.com` 域名
- 短信验证码固定返回 `123456`（仅测试环境）
- token 为模拟 JWT 字符串，无需真实校验
- 用户数据固定返回一条测试用户记录
