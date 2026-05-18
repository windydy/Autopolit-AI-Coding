# 技术方案 - todo-settings-api

## 1. 需求摘要

在 `sample-api/`（FastAPI + SQLite + SQLAlchemy）中为当前登录用户提供通知偏好读写能力：在 `users` 表新增 `notify_email`、`notify_push` 两列，暴露 `GET` / `PUT /api/v1/me/notification-settings` 两个需鉴权接口，并用 pytest 覆盖成功路径与 401、422 错误路径。不实现真实邮件/推送发送，不提供管理端批量修改。

## 2. 影响模块列表

| 模块 / 文件 | 变更类型 | 关联 AC |
| ----------- | -------- | ------- |
| `sample-api/alembic.ini` | 新增 | AC2 |
| `sample-api/alembic/env.py` | 新增 | AC2 |
| `sample-api/alembic/versions/*_add_user_notification_columns.py` | 新增 | AC2 |
| `sample-api/app/db.py` | 新增 | AC1, AC2 |
| `sample-api/app/models/user.py` | 新增 | AC1, AC2 |
| `sample-api/app/schemas/notification_settings.py` | 新增 | AC1, AC2, AC4 |
| `sample-api/app/auth/deps.py` | 新增 | AC1, AC2, AC3 |
| `sample-api/app/auth/jwt.py` | 新增 | AC3 |
| `sample-api/app/routers/notification_settings.py` | 新增 | AC1, AC2, AC3, AC4 |
| `sample-api/app/main.py` | 修改 | AC1, AC2, AC3 |
| `sample-api/tests/conftest.py` | 新增 | AC5 |
| `sample-api/tests/test_notification_settings.py` | 新增 | AC5 |
| `sample-api/requirements.txt`（或 `pyproject.toml`） | 修改 | AC5 |

> 说明：fixture 当前仅含 `/health` 占位实现；本方案按 requirement 所述「已有 users 表与 JWT 鉴权」补齐最小可运行骨架（User 模型、JWT 依赖、路由挂载），使通知偏好功能可独立验收。

## 3. 技术方案详情

### 3.1 模块划分

| 层级 | 职责 |
| ---- | ---- |
| **数据层** `app/models/user.py` | `User` ORM：主键 `id`，鉴权字段（如 `email`），`notify_email`（bool，默认 `True`），`notify_push`（bool，默认 `False`） |
| **数据库会话** `app/db.py` | SQLAlchemy `engine` / `SessionLocal` / `get_db` 依赖；SQLite 文件路径可配置（测试用内存库） |
| **鉴权** `app/auth/jwt.py` + `app/auth/deps.py` | 签发/校验 JWT；`get_current_user` 从 `Authorization: Bearer <token>` 解析 `sub` 并加载当前用户，失败抛 401 |
| **契约** `app/schemas/notification_settings.py` | `NotificationSettingsOut`（响应）、`NotificationSettingsUpdate`（PUT 请求体，两字段均必填 bool） |
| **路由** `app/routers/notification_settings.py` | `GET` 读当前用户偏好；`PUT` 全量写入两字段后提交事务 |
| **入口** `app/main.py` | 注册 `APIRouter(prefix="/api/v1")`，挂载 notification-settings 路由；保留 `/health` |
| **迁移** `alembic/` | 版本化 DDL：为 `users` 表添加两列及 server default |
| **测试** `tests/` | `TestClient` + 测试库：覆盖 GET/PUT 成功、401、422 |

### 3.2 数据流

```
客户端
  → Authorization: Bearer <JWT>
  → FastAPI 路由 /api/v1/me/notification-settings

GET:
  get_current_user → 从 DB 加载 User
  → 读取 user.notify_email, user.notify_push
  → 200 NotificationSettingsOut

PUT:
  get_current_user
  → 解析 body（Pydantic：两字段缺失 → 422）
  → user.notify_email = body.notify_email
  → user.notify_push = body.notify_push
  → db.commit()
  → 200 NotificationSettingsOut（与 GET 同结构）

未带/无效 token:
  → 401 {"detail": "Not authenticated"}（或等价统一文案）
```

### 3.3 关键实现路径（伪代码）

```python
# schemas/notification_settings.py
class NotificationSettingsOut(BaseModel):
    notify_email: bool
    notify_push: bool

class NotificationSettingsUpdate(BaseModel):
    notify_email: bool  # 必填，无默认值
    notify_push: bool

# routers/notification_settings.py
router = APIRouter(prefix="/me", tags=["me"])

@router.get("/notification-settings", response_model=NotificationSettingsOut)
def get_notification_settings(
    current_user: User = Depends(get_current_user),
):
    return NotificationSettingsOut(
        notify_email=current_user.notify_email,
        notify_push=current_user.notify_push,
    )

@router.put("/notification-settings", response_model=NotificationSettingsOut)
def put_notification_settings(
    body: NotificationSettingsUpdate,
    current_user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    current_user.notify_email = body.notify_email
    current_user.notify_push = body.notify_push
    db.add(current_user)
    db.commit()
    db.refresh(current_user)
    return NotificationSettingsOut(
        notify_email=current_user.notify_email,
        notify_push=current_user.notify_push,
    )

# auth/deps.py — 无 token 或无效 → HTTPException(401)
def get_current_user(
    credentials: HTTPAuthorizationCredentials | None = Depends(security),
    db: Session = Depends(get_db),
) -> User:
    if credentials is None:
        raise HTTPException(status_code=401, detail="Not authenticated")
    user_id = decode_access_token(credentials.credentials)
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(status_code=401, detail="Not authenticated")
    return user
```

### 3.4 关键决策

| 决策点 | 选定方案 | 理由（基于项目约束 / 现有架构 / 用户对齐答复） |
| ------ | -------- | ------------------------------------------------ |
| 数据库 schema 变更方式 | **Alembic 迁移** | 用户明确：用 Alembic 迁移，不用启动时 `ALTER TABLE`；可版本化、可回滚、与 CI/多环境一致 |
| PUT 更新语义 | **全量替换，两字段均必填** | 用户明确：PUT 必须带齐 `notify_email`、`notify_push`，不支持部分更新；与 requirement AC4（缺字段 422）一致，用 Pydantic 模型两字段无默认值即可 |
| 偏好存储位置 | **users 表两列** | requirement 已定：不建独立 preferences 表 |
| 鉴权范围 | **仅当前 JWT 对应用户** | requirement：只能读写自己的偏好；路由挂在 `/me` 下，写库对象始终为 `get_current_user` 返回值 |
| 默认值 | **notify_email=true, notify_push=false** | requirement 澄清决策；迁移脚本 column `server_default` 与 ORM `default` 保持一致 |
| API 版本前缀 | **`/api/v1`** | requirement 接口路径已定 |

## 4. 接口契约

| 方法 | 路径 | 请求 | 响应 | 错误码 |
| ---- | ---- | ---- | ---- | ------ |
| GET | `/api/v1/me/notification-settings` | 无 body；Header: `Authorization: Bearer <token>` | `200` `{ "notify_email": bool, "notify_push": bool }` | `401` 未登录或 token 无效 |
| PUT | `/api/v1/me/notification-settings` | `200` 同 GET 结构；Body JSON **必须**含：`notify_email` (bool)、`notify_push` (bool) | `200` `{ "notify_email": bool, "notify_push": bool }` | `401` 未登录；`422` body 缺字段或类型非 bool |

**422 示例**（仅传一个字段）：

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

**401 示例**：

```json
{ "detail": "Not authenticated" }
```

## 6. 测试策略

| 测试类型 | 覆盖目标 | 关联 AC |
| -------- | -------- | ------- |
| API 单元/集成测试（pytest + `httpx.TestClient`） | GET 成功返回当前用户两字段 | AC1 |
| 同上 | PUT 更新后 GET/PUT 响应一致且持久化（同 session 或新请求查库） | AC2 |
| 同上 | 无 `Authorization` 或非法 token → 401 | AC3 |
| 同上 | PUT `{}` 或只含单字段 → 422 | AC4 |
| 同上 | 上述用例集中于 `test_notification_settings.py` | AC5 |

**测试夹具建议**（`tests/conftest.py`）：

- 使用内存 SQLite 或临时文件库；`dependency_overrides` 注入 `get_db`
- `create_user` + `issue_token(user_id)` 工厂方法，避免重复样板
- 每个测试前 `Base.metadata.create_all` 或跑 Alembic upgrade（二选一，团队内统一；推荐测试库 `create_all` 加速，迁移脚本单独用测试验证）

| 用例 ID | 场景 | 期望 |
| ------- | ---- | ---- |
| T1 | 有效 token GET | 200，字段与 DB 一致 |
| T2 | 有效 token PUT 两字段 | 200，再次 GET 值已更新 |
| T3 | 无 header GET/PUT | 401 |
| T4 | PUT 缺少 `notify_push` | 422 |
| T5 | PUT 缺少 `notify_email` | 422 |

## 7. 迁移

**工具**：Alembic（`alembic revision --autogenerate` 或手写 revision）。

**升级脚本**（`alembic/versions/xxxx_add_user_notification_columns.py`）：

```python
def upgrade():
    op.add_column(
        "users",
        sa.Column("notify_email", sa.Boolean(), nullable=False, server_default=sa.true()),
    )
    op.add_column(
        "users",
        sa.Column("notify_push", sa.Boolean(), nullable=False, server_default=sa.false()),
    )
    # SQLite: 若 server_default 行为受限，upgrade 后可选 op.alter_column 去掉 server_default，仅保留 ORM default

def downgrade():
    op.drop_column("users", "notify_push")
    op.drop_column("users", "notify_email")
```

**执行**：部署前 `alembic upgrade head`；本地/CI 文档注明依赖顺序（先 users 表存在，再本 revision）。

**校验**：升级后对已有行抽样 `SELECT notify_email, notify_push`，确认分别为 `1/0`（或 true/false）；新注册用户由 ORM 默认填充。

## 8. 回滚方案

| 步骤 | 动作 |
| ---- | ---- |
| 1 | 部署回滚到不含本功能的应用版本（路由不存在，旧客户端若调用将 404） |
| 2 | 数据库执行 `alembic downgrade -1`（或指定 revision），删除 `notify_email`、`notify_push` 列 |
| 3 | 数据一致性 | 回滚后列内偏好数据丢失；requirement 范围外无下游消费，可接受。若未来有推送服务读列，须先停写再降级 |

**注意**： downgrade 前确认无其他 migration 依赖本 revision 的 head；生产建议备份 SQLite 文件或快照。

## 9. 生态影响分析

| 维度 | 影响内容 | 需要同步更新的文件 |
| ---- | -------- | ------------------ |
| 测试体系 | 新增 pytest 用例与 conftest | `tests/test_notification_settings.py`, `tests/conftest.py` |
| 依赖 | 增加 `alembic`, `python-jose`（或 `pyjwt`）, `passlib` 等（若尚未存在） | `requirements.txt` / `pyproject.toml` |
| 配置 | `DATABASE_URL`、JWT `SECRET_KEY` 环境变量（测试用固定值） | `.env.example`（若项目有） |
| CI | pipeline 增加 `alembic upgrade head` + `pytest` | CI 配置文件（若存在） |
