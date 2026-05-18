# 需求澄清结论 - todo-settings-api

## 需求来源

- 用户口述：在 `sample-api/` 中增加通知偏好读写接口

## 实现工程

- 目标目录：`sample-api/`（FastAPI + SQLite，已有 `users` 表与 JWT 鉴权中间件）
- 技术栈：Python 3.11 / FastAPI / SQLAlchemy / pytest

## 澄清决策

1. **数据模型**：在 `users` 表新增 `notify_email`（bool，默认 true）、`notify_push`（bool，默认 false）两列；不做独立 preferences 表。
2. **接口范围**：`GET /api/v1/me/notification-settings` 与 `PUT /api/v1/me/notification-settings`，均需登录。
3. **校验**：PUT 请求体必须包含两个布尔字段；缺失字段返回 422。
4. **权限**：仅允许修改当前登录用户自己的偏好。

## 验收标准（AC）

| ID | 描述 |
|----|------|
| AC1 | 已登录用户可 GET 自己的通知偏好 |
| AC2 | 已登录用户可 PUT 更新两项偏好并持久化 |
| AC3 | 未登录访问返回 401 |
| AC4 | PUT 缺字段返回 422 |
| AC5 | 单元测试覆盖 GET/PUT 成功与 401/422 |

## 仍存模糊点（移交 tech-spec）

- 数据库迁移用 Alembic 还是启动时 `ALTER TABLE` 由 tech-spec 决定
- PUT 是否支持部分更新（PATCH 语义）由 tech-spec 与用户确认

## 范围边界

### 范围内

- 两列迁移、两个 API、pytest

### 范围外

- 实际发送邮件/推送
- 管理端批量修改用户偏好
