# 修改密码 / 忘记密码 Mock API

> 对应需求：`.autopilot/change-password/requirement.md`  
> 域名：`https://mock.example.com`（由 `MockURLProtocol` 拦截）  
> 公共响应：`{ "code": number, "message": string, "data": object | null }`

## Demo 测试口令（验收用）

| 场景 | 字段 | 固定值 |
| ---- | ---- | ------ |
| F1 旧密码 | `oldPassword` | `OldPass1` |
| F2 重置验证码 | `smsCode` | `123456` |
| F2 手机号 | `phone` | 任意 11 位大陆手机号（`1` 开头） |

---

## 1. 发送重置验证码

```
POST /api/auth/send-reset-sms
```

### 请求

```json
{ "phone": "13800138000" }
```

### 成功 `code: 0`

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

### 错误

| code | message | 说明 |
| ---- | ------- | ---- |
| 4004 | 发送过于频繁 | 与登录 send-sms 对齐（本期 Mock 可不主动返回） |
| 4002 | 手机号格式错误 | 非 11 位或非 `1` 开头 |

---

## 2. 重置密码（忘记密码）

```
POST /api/auth/reset-password
```

### 请求

```json
{
  "phone": "13800138000",
  "smsCode": "123456",
  "newPassword": "NewPass1"
}
```

### 成功 `code: 0`

```json
{ "code": 0, "message": "success", "data": null }
```

### 错误

| code | message | 说明 |
| ---- | ------- | ---- |
| 4013 | 验证码错误或已过期 | 与 sms-login `4003` 语义对齐 |
| 4002 | 手机号格式错误 | |
| 4007 | 密码格式不符合要求 | 服务端二次校验失败时返回 |

---

## 3. 修改密码（已登录）

```
POST /api/auth/change-password
Authorization: Bearer <loginToken>
```

### 请求

```json
{
  "oldPassword": "OldPass1",
  "newPassword": "NewPass2"
}
```

### 成功 `code: 0`

```json
{ "code": 0, "message": "success", "data": null }
```

### 错误

| code | message | 说明 |
| ---- | ------- | ---- |
| 4011 | 旧密码错误 | 保持登录态 |
| 4001 | 未登录或 token 无效 | 客户端应跳转登录 |
| 4007 | 密码格式不符合要求 | |
| 4008 | 新密码不能与旧密码相同 | |
