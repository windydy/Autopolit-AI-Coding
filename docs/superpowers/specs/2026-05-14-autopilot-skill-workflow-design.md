# Autopilot AI 研发工作流 - 设计文档

- 日期：2026-05-14
- 状态：待评审
- 目标：将 `GOAL.md` 描述的 AI 研发工作流落地为一套可复用的 skill 与子 agent

## 1. 目标与范围

### 1.1 目标

构建一套覆盖研发全流程（需求 → 技术方案 → Plan 拆分 → 开发 → 需求级 review）的 AI Autopilot 工作流，以 SKILL.md 为载体，跨运行时可用（Cursor / Claude Code / 独立 runtime 均可加载）。

### 1.2 范围

- 5 个阶段 skill（autopilot 总入口 + 4 个阶段 skill + 1 个最终验收 skill）
- 4 个子 agent prompt 模板
- 1 套运行时工作目录约定
- 现有 `agents/*.md` 的迁移路径

### 1.3 非目标

- 不实现 Jira / Eolink / Figma 自动集成（仅在 skill 内说明"如运行时支持则使用"）
- 不实现 git 自动 commit / 自动测试 / 知识沉淀（GOAL.md 未要求）
- 不绑定特定 IDE 或运行时

## 2. 关键设计决策

| # | 决策 | 选择 | 理由 |
|---|---|---|---|
| D1 | 载体形态 | 通用 SKILL.md（参考 superpowers 模式） | 跨运行时可用 |
| D2 | 入口形态 | autopilot 总入口 + 5 个阶段 skill 都可独立触发 | 一句话启动 / 单阶段调试两不误 |
| D3 | Iron Law 组织 | 每个 SKILL.md 与每个子 agent prompt 自包含 Iron Law；不设全局文件 | 全局文件不会被 skill 自动加载 |
| D4 | 多轮交互机制 | LLM 原生自然语言追问，不强依赖 AskQuestion 类工具 | 工具中性，跨平台一致 |
| D5 | 子 agent 调度方式 | 抽象为"派生子 agent + 传入 prompt"，具体派生方式由运行时决定 | 工具中性 |
| D6 | 状态/上下文传递 | 文件系统驱动；状态文件为 `workflow.md`（人类可读 markdown） | 跨运行时通用 + 人可读 |
| D7 | 工作目录命名 | `.autopilot/<topic-slug>/`，不使用 feature-key/Jira-key | 去除外部系统依赖 |
| D8 | 任务级 review vs 需求级 review | 分层：任务级 review 在 dev-execution 内嵌；需求级 review 作为独立 skill 跑一次 | 关注点分离 |
| D9 | 工具集 | Read / Write / Edit / Bash / Glob / Grep / 派生子 agent | 所有 LLM 编码运行时的最小公共子集 |
| D10 | 现有 8 个 agent 处理 | 重写为 skill / 子 agent prompt；与主流程无关的归档到 `agents.legacy/` | 用户明确指示 |

## 3. 架构总览

### 3.0 执行模式：阶段 skill vs 子 agent

工作流中有两类执行单元，**执行方式不同**：

| 类型 | 文件形式 | 执行方式 | 适用场景 | 实例 |
|---|---|---|---|---|
| **阶段 skill** | `SKILL.md` | 父 agent **Read + follow**（在当前 session 执行） | 需要保持多轮对话上下文、需要承接用户输入 | autopilot、requirement-clarification、tech-spec-design、plan-stories、dev-execution、requirement-review |
| **子 agent** | `*-prompt.md` | 父 skill **派生独立 subagent**，传入 prompt 全文 | 需要隔离上下文、单一职责、串/并行隔离 | domain-developer、spec-checker、quality-reviewer、requirement-checker |

**为什么阶段 skill 不能被派生为独立子 agent？**
- 子 agent 派生时传入的是固定 prompt，没有"多轮和用户对话"的能力
- 需求澄清等阶段必须多轮和用户交互，只能在当前 session 完成
- 子 agent 适合"我给你完整任务，你独立完成后汇报"的场景

**子 agent 的派生方式**（工具中性）：
- 运行时若提供 Task tool / subagent 调度 → 用之
- 运行时若提供独立 LLM call API → 用之
- 父 skill 不依赖特定调度方式；只描述"派生一个新 agent，传入指定 prompt 文件全文"

### 3.1 目录布局

```
项目根/
├── README.md                                       # 工作流使用说明
├── GOAL.md                                         # 项目目标（保留）
├── docs/superpowers/specs/                         # 设计文档归档
│
├── agents.legacy/                                  # 旧资产归档
│   ├── qa_tester.md                                # GOAL 未要求测试阶段
│   ├── commit_agent.md                             # GOAL 未要求自动提交
│   └── knowledge_steward.md                        # GOAL 未要求知识沉淀
│
├── skills/
│   ├── autopilot/
│   │   └── SKILL.md                                # 阶段 0：总入口
│   ├── requirement-clarification/
│   │   └── SKILL.md                                # 阶段 1：需求澄清
│   ├── tech-spec-design/
│   │   └── SKILL.md                                # 阶段 2：技术方案
│   ├── plan-stories/
│   │   └── SKILL.md                                # 阶段 3：Plan 拆分
│   ├── dev-execution/
│   │   ├── SKILL.md                                # 阶段 4：开发执行
│   │   ├── domain-developer-prompt.md              # 子 agent：领域专业开发
│   │   ├── spec-checker-prompt.md                  # 子 agent：spec 实现检查
│   │   └── quality-reviewer-prompt.md              # 子 agent：代码质量检查
│   └── requirement-review/
│       ├── SKILL.md                                # 阶段 5：需求级最终验收
│       └── requirement-checker-prompt.md           # 子 agent：需求实现检查
│
└── .autopilot/<topic-slug>/                        # 运行时产物
    ├── workflow.md                                 # 工作流状态（人类可读）+ 原始需求输入索引
    ├── inputs/                                     # 用户启动时提供的原始素材副本
    │   ├── PRD.md                                  # PRD 文档（若用户提供）
    │   └── api-spec.yaml                           # API 文档（若用户提供）
    ├── requirement.md                              # 阶段 1 产出
    ├── tech-spec.md                                # 阶段 2 产出
    ├── plan.md                                     # 阶段 3 产出
    ├── tasks/
    │   ├── 01-<slug>/
    │   │   ├── implementation.md                   # 开发汇报
    │   │   ├── spec-check.md                       # spec 检查报告
    │   │   └── quality-check.md                    # 质量检查报告
    │   └── 02-<slug>/...
    └── requirement-review.md                       # 阶段 5 产出（最终验收）
```

### 3.2 阶段流转

```
[开始]
   ↓
autopilot 读 workflow.md
   ↓
┌─────────────────────────────┐
│ 1. requirement-clarification │ ← 多轮澄清 ← 用户
└──────────────┬──────────────┘
               ↓ requirement.md
          [人门禁 confirm]
               ↓
┌─────────────────────────────┐
│ 2. tech-spec-design          │
└──────────────┬──────────────┘
               ↓ tech-spec.md
          [人门禁 confirm]
               ↓
┌─────────────────────────────┐
│ 3. plan-stories              │
└──────────────┬──────────────┘
               ↓ plan.md
          [人门禁 confirm]
               ↓
┌────────────────────────────────────────────────┐
│ 4. dev-execution                               │
│  循环每个 task：                                │
│    domain-developer → spec-checker             │
│      ↑ fail              ↓ pass                │
│      └── quality-reviewer ──→ 任务完成         │
└──────────────┬─────────────────────────────────┘
               ↓ tasks/*/*.md
               ↓
┌─────────────────────────────┐
│ 5. requirement-review        │
│  requirement-checker 对照    │
│  requirement.md 整体验收     │
└──────────────┬──────────────┘
               ↓ requirement-review.md
          [人门禁 final accept]
               ↓
            [结束]
```

## 4. 各 skill 详细设计

### 4.0 所有阶段 skill 的通用约定

为保证 workflow.md 读写一致性，所有阶段 skill（4.2-4.6）遵循以下约定：

**进入时（Phase 0）**：
- 读 `.autopilot/<topic-slug>/workflow.md`
- 验证 `current_stage` 是否与本 skill 阶段匹配；不匹配则在 Report 中说明并返回 BLOCKED
- 读"原始需求输入"章节获取需求素材
- 读前置阶段产物（如 tech-spec-design 读 requirement.md）

**执行中**：
- 产出本阶段产物文件到 `.autopilot/<topic-slug>/` 下
- 不修改 workflow.md（这是 autopilot 的职责，遵循 L1 集中责任）

**退出时（Phase Last）**：
- 返回标准化 Report（见第 7.1 节 L2 字段约定）
- 不写 workflow.md，由 autopilot 根据 Report 代写

**独立触发场景**（非 autopilot 调用）：
- 阶段 skill 完成后在对话里输出 Report 全文给用户
- 用户决定是让 autopilot 帮写 workflow.md，还是手工粘贴
- 阶段 skill 自己不主动写 workflow.md，保持"集中责任"纯粹性

### 4.1 `autopilot` - 总入口

**触发条件**：用户表达"启动 AI Autopilot 工作流 / 用 autopilot 帮我做这个需求"等意图。

**两种启动场景**：

| 场景 | 触发方式 | 需求输入来源 |
|---|---|---|
| **Cold start** | 用户首次说"我要做 X" | autopilot Phase 0 主动收集（口述 / PRD / Figma / API / Jira 任意组合） |
| **Resume** | 用户说"继续 <topic-slug>"，或 autopilot 检测到 `.autopilot/<topic-slug>/` 已存在 | `workflow.md` 的"原始需求输入"章节 + 已产出的 markdown 文件 |

**Cold start 完整流程**：

```
Phase 0：判断 cold start vs resume
   - 用户明示 topic-slug、或对话识别出已有工作目录 → resume
   - 否则 → cold start，进入输入收集子流程：
       0.1 主动询问用户提供原始需求输入（任意组合，至少一项）：
           ┌─ 口述描述（用户直接在对话里写的需求文本）
           ├─ PRD 文档路径（本地文件，autopilot 读取后复制到 inputs/）
           ├─ Figma 链接（仅记录 URL，由后续阶段按需通过 MCP 解析）
           ├─ API 文档（链接或本地文件，eolink MCP 按需调用）
           └─ Jira / 其他外部链接（按需）
       0.2 至少一项就位后，从中提取需求摘要 + 生成 topic-slug（kebab-case）
       0.3 创建 .autopilot/<topic-slug>/ 与 inputs/ 子目录
       0.4 把用户提供的本地文件复制到 inputs/（链接类素材不复制，只记录 URL）
       0.5 初始化 workflow.md：
           - 元信息（主题、创建时间、current_stage=requirement-clarification）
           - "原始需求输入"章节（口述文本、PRD 路径、Figma URL、API 链接、Jira 链接、备注）
           - 空的产物索引与阶段决策日志

Phase 1：决策下一步
   - 读 workflow.md 的 current_stage 与"原始需求输入"章节
   - Read 对应阶段 skill 的 SKILL.md
   - follow 该 SKILL.md（在当前 session 执行，不派生子 agent）
   - 注意：原始需求输入已写入 workflow.md，所有阶段 skill 都从这里读，无需依赖会话历史

Phase 2：阶段 skill 执行
   - 阶段 skill 完成后产出文件 + 返回标准化 Report（见第 7.1 节 L2 字段约定）
   - autopilot 是 workflow.md 的唯一持续写者，阶段 skill 自己不写

Phase 3：写 workflow.md（MANDATORY，根据 L1 集中责任）
   - 根据 Report 的 files_produced 更新"产物索引"章节
   - 根据 next_stage_suggestion 更新 current_stage 字段
   - 追加一条带时间戳的"阶段决策日志"
   - 若 status = BLOCKED / NEEDS_CONTEXT，记录 error_reason 但不推进 current_stage

Phase 4：人门禁
   - 向用户呈现"上阶段产物路径 + 摘要 + Report concerns"
   - 等用户 confirm 才进入下一阶段
   - 用户可选择：直接进入下一阶段 / 修改上阶段产物再继续 / 停止
```

**输入收集时的兜底规则**：
- 用户只给了 Figma 链接但运行时没有 figma MCP → 提示用户：要么提供 PRD 文档作为补充、要么先在外部把设计稿要点写成文字给 autopilot
- 用户只给了一句话"做个登录页"（信息严重不足）→ autopilot 不要在 Phase 0 死磕澄清细节（那是 requirement-clarification 的职责），只需确认"是否还有 PRD / Figma 等素材"，没有就把这句话作为唯一输入进入下一阶段
- 用户提供了多个素材但有冲突（如 PRD 与 Figma 矛盾）→ autopilot 不做判定，把冲突项也记录到 workflow.md "备注"字段，由 requirement-clarification 阶段澄清

**职责**：
- Cold start 时主动收集原始需求输入并初始化工作目录与 workflow.md
- Resume 时读取 `.autopilot/<topic-slug>/workflow.md` 判断当前阶段
- 决定加载哪个阶段 skill 的 SKILL.md
- 阶段切换时输出"上阶段产物路径 + 等待用户 confirm"作为人门禁
- 任何阶段返回 BLOCKED 时上报用户

**Iron Law**：
- NO STAGE TRANSITION WITHOUT USER CONFIRM
- NO PARALLEL STAGES
- NO STATE LOSS（每次阶段 skill 返回 Report 后必须更新 `workflow.md`）
- NO STAGE START WITHOUT INPUTS RECORDED（cold start 时必须至少收集到一项原始需求输入并写入 workflow.md）
- AUTOPILOT IS THE ONLY WRITER OF workflow.md（L1 集中责任）

**输入**：用户的初始需求素材（口述 / PRD 文件 / Figma 链接 / API 文档 / Jira 链接 任意组合）
**输出**：`workflow.md` 持续更新；最终引导用户跑完 5 个阶段

### 4.2 `requirement-clarification` - 阶段 1

**职责**：
- 读取 `workflow.md` 的"原始需求输入"章节作为起点（不依赖会话历史）
- 读取 `inputs/` 下用户提供的本地素材（PRD、API 文档等）
- 按需通过 MCP 解析链接类素材（Figma、eolink、Jira）
- 探索代码库（Glob/Grep）获取相关模块上下文
- 多轮自然语言追问用户，直到关键信息齐全
- 产出 `requirement.md`

**Iron Law**：
- NO ANALYSIS WITHOUT SOURCE VERIFICATION
- NO ASSUMPTION WITHOUT EVIDENCE
- NO MISSING INFO LEFT UNDOCUMENTED
- FIGMA-MCP IS THE ONLY UI TRUTH（如运行时支持）

**输出**：`requirement.md` 含
- 需求摘要
- 用户故事 / 功能点
- 验收标准（可测试条目）
- 边界（做什么 / 不做什么）
- 风险与缺失信息
- UI 设计上下文（如有）
- API 契约上下文（如有）
- 代码库相关模块清单

### 4.3 `tech-spec-design` - 阶段 2

**职责**：基于 `requirement.md` 产出技术方案。

**Iron Law**：
- NO SPEC WITHOUT ALL REQUIRED SECTIONS
- NO SPEC FINALIZED WITHOUT SOCRATIC SELF-VALIDATION
- NO ARCHITECTURE DECISION WITHOUT EVIDENCE
- FIGMA-MCP IS THE UI TRUTH SOURCE

**必填章节**（缺一不可，不适用写 "N/A: [理由]"）：
1. 需求摘要
2. 影响模块列表（标注新增/修改/删除）
3. 技术方案详情（模块划分、数据流、关键实现路径、伪代码）
4. 接口契约
5. UI 实现方案（如涉及）
6. 测试策略
7. 是否涉及迁移
8. 回滚方案
9. 生态影响分析（测试体系 / 构建 CI / 文档 / 配置 / 项目约定）
10. 风险评估

**苏格拉底自验问题**（在定稿前自问）：
- 为什么选这个方案而不是替代方案 X？
- 并发量翻 10 倍方案还成立吗？
- 哪些假设不成立方案会崩溃？
- 回滚时数据一致性如何保证？
- 测试策略是否覆盖所有影响模块？
- 每个需求点都有对应方案覆盖？是否超出需求范围？

**输出**：`tech-spec.md`

### 4.4 `plan-stories` - 阶段 3

**职责**：基于 `tech-spec.md` 拆分为有序任务。

**Iron Law**：
- NO TASK WITHOUT ACCEPTANCE CRITERIA
- NO PLAN WITHOUT APPROVED SPEC
- NO PARALLEL TASKS – SERIAL EXECUTION ONLY

**拆分原则**：
1. 粒度：单任务 0.5-2 天
2. 依赖序：底层先于上层
3. 测试依赖：测试目标编译依赖必须满足
4. 可验收：每任务独立验收标准
5. 串行：同时只有一个任务处于开发中

**输出**：`plan.md` 含任务列表，每个任务含
- order
- title（动词开头）
- description
- acceptance_criteria
- estimated_effort
- dependencies

### 4.5 `dev-execution` - 阶段 4

**职责**：按 `plan.md` 逐任务串行执行 dev → spec-check → quality-check 循环。

**Iron Law**：
- NO TASK COMPLETION WITHOUT BOTH REVIEWS PASSED
- NO PARALLEL TASKS
- NO MODIFICATION OUTSIDE CURRENT TASK SCOPE
- NO REVIEW SKIP

**单任务执行流程**：

```
开始任务 N
  ↓
派生 domain-developer 子 agent（传入：plan.md 中任务 N 全文 + tech-spec.md 相关章节）
  ↓ 子 agent 返回 DONE / DONE_WITH_CONCERNS / BLOCKED / NEEDS_CONTEXT
  ↓ 处理状态（参考 superpowers handling 模式）
  ↓ implementation.md 写入
  ↓
派生 spec-checker 子 agent（传入：tech-spec.md + implementation.md + 任务变更文件清单）
  ↓ pass / fail
  ↓ spec-check.md 写入
  ↓ fail：返回 developer 修复 → 重新 spec-check
  ↓ pass
派生 quality-reviewer 子 agent（传入：变更代码、quality-check.md 写入）
  ↓ pass / fail
  ↓ fail：返回 developer 修复 → 重新 quality-check（spec 不必重检，除非修复涉及方案变更）
  ↓ pass
任务 N 完成 → 任务 N+1
```

**子 agent prompt 模板**（统一结构）：
- Iron Law
- Red Flags
- Before You Begin
- Your Job
- When You're in Over Your Head
- Self-Review
- Report Format（必含 Status 枚举）

### 4.6 `requirement-review` - 阶段 5（独立 skill）

**职责**：所有任务完成后，对照 `requirement.md` 全面验收整体交付。

**Iron Law**：
- NO PASS WITHOUT ALL ACCEPTANCE CRITERIA VERIFIED
- VERIFY AGAINST `requirement.md`, NOT `tech-spec.md`
- NO MISSING REQUIREMENT TOLERATED

**职责细节**：
- 读 `requirement.md` 提取所有验收标准
- 读所有 `tasks/*/implementation.md` 汇总交付
- 派生 1 个 `requirement-checker` 子 agent，逐条核对
- 输出 `requirement-review.md`：每条验收标准的 PASS / FAIL / PARTIAL + 证据

**与 dev-execution 中 spec-checker 的差异**：
| 维度 | spec-checker | requirement-checker |
|---|---|---|
| 时机 | 每任务跑一次 | 全部任务完成后跑一次 |
| 验收基准 | `tech-spec.md` 中本任务相关章节 | `requirement.md` 全部验收标准 |
| 目的 | 防止"代码偏离方案" | 防止"方案执行完美但偏离需求" |
| 反馈出口 | 同任务内 developer 修复 | 反馈到 plan-stories 或 dev-execution 补做（由 autopilot 决定） |

**输出**：`requirement-review.md` 含
- 整体结论（APPROVED / CHANGES_REQUESTED）
- 每条验收标准核对表
- 偏离项与建议补做任务

## 5. 工作目录 `.autopilot/<topic-slug>/`

### 5.1 `workflow.md` 结构

```markdown
# Workflow State - <topic-slug>

- 主题：<short title>
- 创建时间：YYYY-MM-DD HH:MM
- 当前阶段：requirement-clarification | tech-spec-design | plan-stories | dev-execution | requirement-review | done
- 当前任务（dev-execution 阶段）：task-XX

## 原始需求输入（autopilot 启动 Phase 0 收集，写入后不再修改）

- 口述描述：
  > 用户在 cold start 时给出的需求原文（可多行）

- PRD：./inputs/PRD.md           （若用户提供了 PRD 文件）
- Figma：https://www.figma.com/file/xxx   （若有）
- API 文档：./inputs/api-spec.yaml 或 https://eolink.xxx   （文件 or 链接）
- Jira：https://jira.xxx/browse/XXX-123   （若有）
- 其他：<其他相关链接或材料>
- 备注：<例如：用户提到 PRD 与 Figma 在登录页样式上有冲突，待 requirement-clarification 阶段澄清>

## 产物索引
- requirement.md：✅（YYYY-MM-DD 完成）
- tech-spec.md：⏳ 进行中
- plan.md：⬜ 未开始
- tasks/：⬜ 未开始
- requirement-review.md：⬜ 未开始

## 阶段决策日志
- [YYYY-MM-DD HH:MM] autopilot cold start，收集原始需求输入完成（PRD + Figma）
- [YYYY-MM-DD HH:MM] requirement-clarification 完成，用户 confirm
- [YYYY-MM-DD HH:MM] tech-spec-design 启动
```

**关键约定**：
- "原始需求输入"章节由 autopilot 在 Phase 0 一次性写入，**后续阶段只读不改**
- 这是所有阶段 skill 的"需求素材入口"——阶段 skill 不依赖会话历史，只读这里
- 本地文件类素材（PRD、API 文档）记录为 `./inputs/<filename>` 相对路径
- 链接类素材（Figma、Jira、eolink URL）记录原 URL，由阶段 skill 在需要时通过对应 MCP 解析

### 5.2 中断恢复

**Cold start（无工作目录）**：
- autopilot Phase 0 主动收集原始需求输入（口述 / PRD / Figma / API / Jira 任意组合，至少一项）
- 生成 topic-slug 并创建 `.autopilot/<topic-slug>/` 与 `inputs/` 子目录
- 把本地文件复制到 `inputs/`，链接类素材在 workflow.md 记录 URL
- 初始化 workflow.md（含"原始需求输入"章节）
- 进入 requirement-clarification 阶段

**Resume（工作目录已存在）**：
- 任何 skill 启动时先读 `workflow.md`
- 文件存在 → 按 current_stage 决定继续点
- 当前阶段 = dev-execution → 按"当前任务"决定继续点
- "原始需求输入"章节 + 已产出的 markdown 文件（requirement.md / tech-spec.md / plan.md）作为上下文恢复
- Resume 时 autopilot 不再询问原始输入（除非用户主动要求补充）

**资源恢复优先级**：workflow.md（状态 + 原始需求输入） > 已产出 markdown 文件（阶段产物） > inputs/ 下原始素材 > 用户对话原文（仅 cold start 才用）

## 6. 现有 agents 迁移映射

| 现有 agent | 去向 | 备注 |
|---|---|---|
| `requirement_analyst.md` | → `skills/requirement-clarification/SKILL.md` | 去掉 Jira/编排器假设；加入多轮交互能力 |
| `tech_spec_designer.md` | → `skills/tech-spec-design/SKILL.md` | 保留 Phase 1-5 结构、苏格拉底自验、必填章节 |
| `story_planner.md` | → `skills/plan-stories/SKILL.md` | 保留拆分原则；去掉 Jira 故事创建 |
| `developer.md` | → `skills/dev-execution/domain-developer-prompt.md` | 重写为子 agent prompt（superpowers 风格） |
| `code_reviewer.md` Phase 1 | → `skills/dev-execution/spec-checker-prompt.md` | spec 一致性 |
| `code_reviewer.md` Phase 2 | → `skills/dev-execution/quality-reviewer-prompt.md` | 代码质量 |
| —（GOAL 新增） | → `skills/requirement-review/SKILL.md` + `requirement-checker-prompt.md` | 需求实现检查独立 skill |
| —（GOAL 新增） | → `skills/autopilot/SKILL.md` | 总编排 |
| `qa_tester.md` | → `agents.legacy/` | GOAL 未要求测试阶段 |
| `commit_agent.md` | → `agents.legacy/` | GOAL 未要求自动提交 |
| `knowledge_steward.md` | → `agents.legacy/` | GOAL 未要求知识沉淀 |

## 7. 稳定执行保障

GOAL.md 要求"工作流稳定执行"。保障机制分为两类：

### 7.1 workflow.md 读写保障（L1 + L2 最小可行方案）

**前提说明**：LLM 没有运行时强制写入机制。我们用 prompt 约束 + 责任集中来 best-effort 保障，不假装有硬强制。

| 层 | 做法 | 在哪生效 |
|---|---|---|
| **L1：集中责任** | autopilot 是 workflow.md 的**唯一持续写者**；阶段 skill 只读不写 | autopilot SKILL.md 的 Phase 3 强制写入步骤 |
| **L2：Report Format 强制字段** | 每个阶段 skill 退出时必须返回标准化 Report；autopilot 根据 Report 写 workflow.md | 每个阶段 SKILL.md 末尾的"Report Format"段 |

**L1 集中责任的细节**：
- autopilot 作为父级 skill，是 workflow.md 的唯一持续管理者
- 阶段 skill 被 autopilot 调用时只读 workflow.md（验证前置阶段就绪），**不写**
- 阶段 skill 通过 Report 返回"我做了什么、产物在哪、建议下一步"，由 autopilot 代写 workflow.md
- 独立触发场景：阶段 skill 完成后在对话里输出 Report，用户决定如何更新 workflow.md（可让 autopilot 帮写、可手工粘贴）

**L2 Report Format 标准字段**（每个阶段 skill 与子 agent 都必须返回）：

```yaml
status: DONE | DONE_WITH_CONCERNS | BLOCKED | NEEDS_CONTEXT
files_produced:
  - path: <相对于工作目录的路径>
    purpose: <文件作用一句话>
current_stage: <本 skill 所属阶段名>
next_stage_suggestion: <建议下一阶段名>，或 "user_confirm_needed" / "blocked_escalation"
concerns: [<如有，列出担忧点；DONE_WITH_CONCERNS 必填>]
error_reason: <BLOCKED / NEEDS_CONTEXT 时必填>
```

autopilot 收到 Report 后：
1. 把 `files_produced` 写入 workflow.md 的"产物索引"章节
2. 把 `next_stage_suggestion` 更新到 workflow.md 的 `current_stage` 字段
3. 在"阶段决策日志"追加一条带时间戳的日志
4. 根据 status 决定是否进入人门禁

### 7.2 其他保障机制

1. **阶段门禁**：autopilot 在阶段切换时等待人 confirm，避免自驱跑偏
2. **子 agent 标准化状态**：所有子 agent 返回 `DONE / DONE_WITH_CONCERNS / BLOCKED / NEEDS_CONTEXT`，父 skill 按状态分支
3. **Iron Law / Red Flags 嵌入每个 skill 与子 agent prompt**：约束随 prompt 一起进入上下文
4. **Review 闭环**：dev-execution 内任一 review fail 必须修复并重检，禁止"先放过"
5. **整体偏离兜底**：requirement-review 阶段对照需求文档总验收，发现偏离反馈到上游阶段补做

### 7.3 局限性（坦诚说明）

- workflow.md 读写约束是 **prompt 层 best-effort 防御**，不是运行时硬强制
- 若 LLM 严重违反 prompt 指令，无法 100% 阻止
- workflow.md 是人类可读的，**用户也能肉眼检查"有没有被更新"**作为最后一道防线

## 8. 待人工确认清单

- [ ] 目录结构与命名（`.autopilot/<topic-slug>/`、`inputs/`、`skills/*/SKILL.md`、`*-prompt.md`）
- [ ] 5 个阶段 skill 与 4 个子 agent 划分
- [ ] autopilot Phase 0 主动收集原始需求输入（口述 / PRD / Figma / API / Jira 任意组合）
- [ ] workflow.md 含"原始需求输入"章节，作为所有阶段 skill 的需求素材入口
- [ ] workflow.md 读写保障：L1 集中责任（autopilot 唯一写者）+ L2 Report Format 强制字段
- [ ] 所有阶段 skill 遵循第 4.0 节通用约定（进入读、不写、退出返 Report）
- [ ] dev-execution 内部 review 顺序：domain-developer → spec-checker → quality-reviewer
- [ ] requirement-review 作为独立 skill 在所有任务完成后跑一次
- [ ] Iron Law 拆到每个 skill 与子 agent prompt，不设全局文件
- [ ] 现有 agents 的迁移与归档方案
- [ ] 工具中性原则（不强依赖 IDE 特定工具）

---

WARNING：本设计文档由 brainstorming skill 流程产出，进入实现前需用户确认。
