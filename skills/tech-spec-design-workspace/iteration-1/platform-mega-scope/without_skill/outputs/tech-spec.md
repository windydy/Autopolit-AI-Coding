# 技术方案 - platform-overhaul

## 1. 需求摘要

同一迭代内完成平台五域统一改造：认证（OAuth2→OIDC + 全量重登）、计费（Stripe→自建 + 历史发票重算）、分析（ClickHouse 集群替换 + 90 天双写）、移动端（登录/会话 SDK 全量升级）、管理后台（RBAC→ABAC + 200+ 路由）。子系统可并行团队开发；交付物为一份 umbrella spec，按域分章。

## 2. 影响模块与跨系统协调

| 域 | 主要变更 | 与其它域接口 |
|----|----------|--------------|
| 认证服务 | IdP/OIDC、session 存储、token 签发 | → 移动端 SDK、管理后台登录、计费 webhook 签名 |
| 计费服务 | 账单引擎、发票、支付适配 | ← 认证 service account；→ 分析（收入事件） |
| 分析管道 | CH 集群、摄入、查询 API | 各域埋点 schema 版本锁定 |
| iOS/Android | Auth SDK、会话刷新 | ← OIDC discovery、token 生命周期 |
| 管理后台 | ABAC 策略、路由守卫 | ← 认证 claims/属性源 |

**协调原则**：各域独立发布流水线；仅 **认证 cutover 日** 与 **移动端强制升级** 需日历对齐（建议 T0 同周，移动端最低版本 gate）。

## 3. 技术方案详情

### 3.1 认证服务（OAuth2 → OIDC）

**模块划分**

- `identity-provider`：OIDC Provider（授权码 + PKCE；保留现有用户目录）
- `session-service`：短期 access token + 可撤销 refresh；Redis 集群存 session 元数据
- `migration-controller`：cutover 开关、旧 OAuth2 client 只读窗口

**数据流**

1. Cutover 前：双协议网关（OAuth2 legacy + OIDC）仅对新 client 开 OIDC。
2. T0：吊销全部 refresh/session；发布「强制重登」公告；legacy OAuth2 token 校验返回 401 + `login_required`。
3. Cutover 后：仅 OIDC；移动端与管理后台使用新 client_id。

**关键实现**

```text
on_cutover_T0():
  session_store.revoke_all()
  legacy_token_validator.disable()
  emit_event("auth.session_mass_revoke")
```

**关键决策**

| 决策点 | 选定方案 | 理由 |
|--------|----------|------|
| Session 失效范围 | 全量一次性 | 需求明确要求全量用户重登 |
| 协议并存期 | ≤7 天只读 legacy | 降低双栈维护成本 |
| Client 迁移 | 按应用分批注册 OIDC client | 并行团队可独立登记 |

**迁移与回滚**

- 迁移：导出现有 OAuth2 client 映射表；批量创建 OIDC client；灰度 5% 流量验证 discovery。
- 回滚：恢复 legacy 校验器 + 自 cutover 起 24h 内新 session 快照回灌（仅灾难回滚；业务接受再次全量登出）。

### 3.2 计费服务（Stripe → 自建账单引擎）

**模块划分**

- `billing-core`：订阅周期、用量计量、发票生成
- `payment-adapter`：支付渠道抽象（首期对接原 Stripe 只读导出 + 新渠道写入）
- `reconciliation`：历史发票重算作业

**数据流**

1. 冻结 Stripe 写操作；只读同步最终账单快照至 `billing_archive`。
2. 重算作业按 `customer_id` 分区并行；输出 diff 报告人工抽检 1%。
3. 切换：新订阅/续费走自建；Stripe webhook 停用。

**关键决策**

| 决策点 | 选定方案 | 理由 |
|--------|----------|------|
| 历史发票 | 离线重算 + diff 门禁 | 满足「历史发票重算」且可审计 |
| 并行度 | 按 customer 分片 | 与认证/分析无强耦合 |

**回滚**：保留 Stripe 只读镜像 90 天；切换失败则回指 webhook 至 Stripe（仅新交易，已写入自建需对账脚本）。

### 3.3 分析管道（ClickHouse 集群替换）

**模块划分**

- `ingest-dual-write`：生产写旧集群 + 新集群（90 天）
- `query-router`：按时间范围路由；90 天后仅新集群
- `backfill-worker`：历史分区批量复制 + 校验 checksum

**数据流**

- D+0～D+90：双写；查询按 `event_time` 合并或主读新、备读旧校验。
- D+90：停旧集群写入；query-router 单写新集群。

**关键决策**

| 决策点 | 选定方案 | 理由 |
|--------|----------|------|
| 双写窗口 | 90 天 | 与需求一致 |
| 一致性 | 异步复制 + 日级对账 | 分析场景可接受最终一致 |

**回滚**：90 天内可切回旧集群只读；双写期间不删旧数据。

### 3.4 移动端（iOS / Android 登录与会话 SDK）

**模块划分**

- `auth-sdk`（共享规范）：OIDC 授权码 + PKCE、secure storage、token refresh
- 平台壳：iOS Keychain / Android EncryptedSharedPreferences

**数据流**

1. SDK 拉取 OIDC discovery（与认证 T0 对齐）。
2. 检测 server `session_revoked` / 401 → 清本地凭证并跳转登录。
3. 强制升级：后端 `min_app_version`；商店与侧载渠道同步发版。

**关键决策**

| 决策点 | 选定方案 | 理由 |
|--------|----------|------|
| 升级策略 | 全量强制（与 auth T0 同周） | 避免旧 OAuth2 会话残留 |
| API 兼容 | SDK major 版本 bump | 与 OIDC claim 变更绑定 |

### 3.5 管理后台（RBAC → ABAC）

**模块划分**

- `policy-engine`：OPA/Cedar 类引擎，属性来自 IdP claims + 资源标签
- `route-guard`：中间件统一 `authorize(action, resource)`
- `route-migration`：200+ 路由映射表（route → action + resource type）

**数据流**

1. 离线生成 RBAC role → ABAC 策略草案；业务方确认例外。
2. 逐模块启用 ABAC（feature flag per 路由前缀）；RBAC 表只读保留 30 天。
3. 全量切换后删除 RBAC 校验路径。

**关键决策**

| 决策点 | 选定方案 | 理由 |
|--------|----------|------|
| 改造粒度 | 按路由前缀分批 | 200+ 路由无法一次上线 |
| 属性源 | 认证 OIDC claims + 资源 DB 标签 | 与认证迁移一致 |

## 4. 接口契约（跨域摘要）

| 方法 | 路径 | 说明 |
|------|------|------|
| GET | `/.well-known/openid-configuration` | OIDC discovery（认证） |
| POST | `/oauth/token` | 授权码换 token |
| POST | `/internal/billing/reconcile` | 重算作业触发（内网） |
| POST | `/v1/events` | 分析双写摄入 |
| GET | `/api/admin/authorize` | 后台 ABAC 预检（可选） |

各域详细 OpenAPI 在实现阶段按团队仓库拆分维护；本 umbrella spec 不重复 40+ AC 级字段定义。

## 5. 测试策略

| 测试类型 | 覆盖目标 |
|----------|----------|
| 契约测试 | OIDC discovery、token 刷新、SDK 与网关 |
| 集成测试 | T0 重登、计费重算抽样、双写对账、ABAC 路由抽样 |
| 混沌/演练 | 认证回滚、CH 单集群故障、计费切换失败 |

## 6. 迁移总览

| 域 | 关键迁移动作 | 窗口 |
|----|--------------|------|
| 认证 | 全量 session 吊销、OIDC client 登记 | T0（1 天） |
| 计费 | Stripe 冻结 + 重算作业 | 2～4 周并行 |
| 分析 | 90 天双写 + backfill | 90 天 |
| 移动端 | 强制升级 | 与 T0 同周 |
| 管理后台 | 路由分批 ABAC | 4～8 周与 T0 重叠 |

## 7. 回滚方案

- **认证**：24h 内可启 legacy 只读（二次全量登出）；超过窗口仅 forward fix。
- **计费**：Webhook 指回 Stripe；自建增量对账。
- **分析**：90 天内读旧集群；停双写即可。
- **移动端**：无法回滚已强制版本；仅热修 SDK。
- **后台**：按路由 flag 回 RBAC 路径（30 天内）。

## 8. 风险评估

| 风险 | 等级 | 缓解措施 |
|------|------|----------|
| T0 全量重登导致支持洪峰 | 高 | 预热客服脚本、登录限流、状态页 |
| 计费重算金额争议 | 高 | diff 报告 + 人工抽检 + 客户通知模板 |
| 双写成本与延迟 | 中 | 采样校验、90 天后硬切 |
| ABAC 策略错误越权 | 高 | 影子模式对比 RBAC 决策 2 周 |
| 单 spec 下游 plan 粒度过粗 | 中 | 各域负责人按章拆 plan（实现阶段） |
