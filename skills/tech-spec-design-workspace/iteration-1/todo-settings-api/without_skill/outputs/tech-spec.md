# 技术方案 - todo-settings-api

## 1. 需求摘要

在 `sample-api/` 中为已登录用户提供通知偏好（邮件、推送）的读写能力：在现有 `users` 表上扩展两列布尔字段，暴露 `GET`/`PUT /api/v1/me/notification-settings`，经 JWT 鉴权仅操作当前用户；配套 Alembic 迁移与 pytest 覆盖成功路径及 401/422。

## 2. 影响模块列表

| 模块 / 文件 | 变更类型 | 关联 AC |
|-------------|----------|---------|
| `sample-api/alembic/versions/<rev>_add_user_notify_columns.py` | 新增 | AC2 |
| `sample-api/app/models/user.py` | 修改 | AC1, AC2 |
| `sample-api/app/schemas/notification_settings.py` | 新增 | AC1, AC2, AC4 |
| `sample-api/app/api/v1/me/notification_settings.py` | 新增 | AC1, AC2, AC3, AC4 |
| `sample-api/app/api/v1/router.py` | 修改 | AC1, AC2 |
| `sample-api/app/services/notification_settings.py` | 新增 | AC1, AC2 |
| `sample-api/app/deps/auth.py` | 复用/补齐 | AC3 |
| `sample-api/tests/test_notification_settings.py` | 新增 | AC5 |

## 3. 技术方案详情

### 3.1 模块划分

| 层级 | 职责 |
|------|------|
| **Router** (`api/v1/me/notification_settings.py`) | 定义路由、依赖注入当前用户、调用 service、映射 HTTP 状态码 |
| **Schema** (`schemas/notification_settings.py`) | Pydantic 请求/响应模型；PUT body 两字段均为必填 `bool` |
| **Service** (`services/notification_settings.py`) | 从 DB 读取/更新当前用户的 `notify_email`、`notify_push` |
| **Model** (`models/user.py`) | SQLAlchemy `User` 实体增加两列及默认值 |
| **Auth deps** (`deps/auth.py`) | `get_current_user`：校验 Bearer JWT，未登录抛 401 |
| **Migration** (Alembic) | 对 `users` 表 `ADD COLUMN`，带 server default |

现有 `sample-api` 仅含 health 端点；实现本需求时需按上表补齐 FastAPI 应用骨架（`main.py` 挂载 v1 路由、DB session、JWT 中间件/依赖），与 requirement 中「已有 users 表与 JWT 鉴权」的约定对齐。

### 3.2 数据流

```
Client (Authorization: Bearer <jwt>)
  → deps.get_current_user → User 实体（含 notify_*）
  → GET: service.get_settings(user) → NotificationSettingsResponse
  → PUT: body 校验（缺字段 → 422）→ service.update_settings(user, body) → commit → Response

DB: users.notify_email (BOOLEAN, default true)
    users.notify_push  (BOOLEAN, default false)
```

### 3.3 关键实现路径（伪代码）

```python
# schemas/notification_settings.py
class NotificationSettingsResponse(BaseModel):
    notify_email: bool
    notify_push: bool

class NotificationSettingsUpdate(BaseModel):
    notify_email: bool  # 必填，无 Optional
    notify_push: bool

# services/notification_settings.py
def get_settings(user: User) -> NotificationSettingsResponse:
    return NotificationSettingsResponse(
        notify_email=user.notify_email,
        notify_push=user.notify_push,
    )

def update_settings(user: User, body: NotificationSettingsUpdate, db: Session):
    user.notify_email = body.notify_email
    user.notify_push = body.notify_push
    db.commit()
    db.refresh(user)
    return get_settings(user)

# router
@router.get("/me/notification-settings", response_model=NotificationSettingsResponse)
def get_notification_settings(current_user: User = Depends(get_current_user)):
    return get_settings(current_user)

@router.put("/me/notification-settings", response_model=NotificationSettingsResponse)
def put_notification_settings(
    body: NotificationSettingsUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return update_settings(current_user, body, db)
```

### 3.4 关键决策

| 决策点 | 选定方案 | 理由 |
|--------|----------|------|
| 数据存储 | `users` 表两列，无独立 preferences 表 | 与 requirement 澄清一致；单用户单行，读写简单 |
| 数据库迁移 | Alembic revision | 用户确认；可版本化、可回滚，优于启动时 `ALTER TABLE` |
| PUT 语义 | 全量替换，请求体必须含两个布尔字段 | 用户确认；Pydantic 必填字段天然 422；不支持 PATCH/部分更新 |
| 权限 | JWT `sub` 对应用户，仅读写 `current_user` | 满足 AC3；无 user_id 路径参数，避免越权 |
| 默认值 | `notify_email=true`, `notify_push=false` | requirement 约定；迁移层 `server_default` + ORM `default` 双保险 |

## 4. 接口契约

| 方法 | 路径 | 请求 | 成功响应 (200) | 错误码 |
|------|------|------|----------------|--------|
| GET | `/api/v1/me/notification-settings` | 无 body；Header: `Authorization: Bearer <token>` | `{"notify_email": true, "notify_push": false}` | 401 未登录 |
| PUT | `/api/v1/me/notification-settings` | `{"notify_email": bool, "notify_push": bool}`（两字段均必填） | 同上，返回更新后值 | 401；422 缺字段或类型非 bool |

**422 示例**（缺 `notify_push`）：

```json
{
  "detail": [
    {
      "type": "missing",
      "loc": ["body", "notify_push"],
      "msg": "Field required"
    }
  ]
}
```

**401**：无 Header、token 无效或过期时，与现有鉴权中间件行为一致。

## 5. 测试策略

| 测试类型 | 覆盖目标 | 关联 AC |
|----------|----------|---------|
| API 单元/集成测试 (`tests/test_notification_settings.py`) | GET 成功返回当前用户偏好 | AC1 |
| 同上 | PUT 更新后 GET 一致、DB 持久化 | AC2 |
| 同上 | 无 token / 无效 token → 401 | AC3 |
| 同上 | PUT `{}` 或仅一个字段 → 422 | AC4 |
| 同上 | 上述用例集中在一个 test 模块，pytest + TestClient | AC5 |

**建议用例清单**：

| 用例 | 步骤 | 断言 |
|------|------|------|
| `test_get_settings_ok` | fixture 创建用户并登录 → GET | 200；body 含两 bool；与 DB 默认一致 |
| `test_put_settings_ok` | PUT `notify_email=false, notify_push=true` → GET | 200；两字段已更新 |
| `test_unauthorized` | 无 Authorization → GET/PUT | 401 |
| `test_put_missing_field` | PUT 仅 `notify_email` | 422 |

测试 DB：使用内存 SQLite 或 pytest fixture 事务回滚；迁移在 fixture 中 `alembic upgrade head` 或等效 `Base.metadata.create_all`（与项目现有测试约定一致）。

## 6. 迁移

**工具**：Alembic（`sample-api/alembic/`）。

**revision 内容（upgrade）**：

```python
def upgrade():
    op.add_column("users", sa.Column("notify_email", sa.Boolean(), nullable=False, server_default=sa.true()))
    op.add_column("users", sa.Column("notify_push", sa.Boolean(), nullable=False, server_default=sa.false()))
    # 可选：upgrade 后 op.alter_column 去掉 server_default，仅保留 ORM default
```

**downgrade**：`DROP COLUMN notify_push`, `DROP COLUMN notify_email`。

**部署顺序**：先执行 `alembic upgrade head`，再发布含新路由的应用版本。

## 7. 回滚方案

1. 回滚应用至旧版本（新路由不可用，旧客户端不受影响）。
2. 若需撤销 schema：`alembic downgrade -1` 删除两列；注意已写入的偏好数据会丢失（本需求可接受）。
3. 回滚期间：旧版本不读新列；若未 downgrade DB，多列对旧代码通常无害（旧 ORM 忽略未知列时需确认 SQLAlchemy 映射范围）。

## 8. 生态影响分析

| 维度 | 影响内容 | 需要同步更新的文件 |
|------|----------|-------------------|
| 测试体系 | 新增 notification settings 测试模块 | `tests/test_notification_settings.py` |
| 构建与 CI | 无变更（沿用 pytest） | — |
| 文档 | 可在 README 补充两个端点示例 | `sample-api/README.md`（可选） |
| 配置 | 无新环境变量 | — |
