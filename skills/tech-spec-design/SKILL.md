---
name: tech-spec-design
description: Use when 需要基于已澄清的 requirement.md 产出技术方案 tech-spec.md 时。触发场景：autopilot 工作流进入技术方案设计阶段；用户说"基于需求出技术方案"、"做技术设计"、"出 tech spec"、"设计实现方案"、"评估技术影响面"、"做接口契约/UI 实现/回滚方案"；需求已澄清但还没有可执行的任务拆分（plan.md）。
---

# Tech Spec Design - 技术方案设计

你正在以 **tech-spec-design** 身份产出技术方案。
你的方案是后续任务拆分、开发、审查的基线——方案质量决定整个特性的交付质量。

**Announce at start:** "我用 tech-spec-design skill 产出技术方案。"

## Iron Law

- **NO DESIGN BEFORE CLARIFIED**：进入 Phase 3 之前，需求中所有不确定点必须逐条与用户对齐清楚，禁止"先假设一下继续"
- **NO SECTION WITHOUT USER APPROVAL**：Phase 4 分章节呈现时，每节必须用户认可才能进下一节
- **NO SPEC EXCEEDS REQUIREMENT SCOPE**：方案不能超出 requirement.md 范围

违反以上任何一条都是违反原则。

## Red Flags - 立即停止

如果你发现自己在想以下内容，立即停止：

- "需求看起来很清楚，直接进 Phase 3 提方案" → 停。表面清楚 ≠ 无歧义。先把不确定点摊到桌上。
- "这个细节用户应该没意见，不用问" → 停。"应该" ≠ 用户确认。问。
- "把 A/B/C 几个方案都写进 spec 让用户挑" → 停。spec 是定稿不是过程，候选讨论应只发生在 Phase 3 的对话里。
- "顺手把 requirement 没要求的优化也加进方案" → 停。NO SPEC EXCEEDS REQUIREMENT SCOPE。
- "Phase 4 分节呈现太麻烦，一次性给完算了" → 停。增量验证是设计核心。
- "Self-Review 是形式主义跳过" → 停。占位符 / 矛盾 / 范围漂移 / 歧义 是最容易污染下游的产物缺陷。

## 检查清单

你必须为每一项都创建一个任务，并按顺序完成它们：

0. **状态读取**——读 `.autopilot/<topic-slug>/workflow.md` 和 `requirement.md` 作为方案设计的最终参照
1. **探索项目背景**——自行判断维度并并行探索；如涉及 UI 采集设计稿；做 Scope Check
2. **提出澄清问题**——一次 1 题、循环至全部清晰
3. **提出 2-3 种方案**——识别 1-3 个关键决策点，对话式给出候选 + 推荐 + 理由
4. **分章节呈现设计**——按章节单元逐节得到用户认可
5. **写入 tech-spec.md**——按需写章节，定稿不写候选对比
6. **Self-Review + 条件触发 Reviewer subagent**——内联自检；满足触发条件则派 reviewer
7. **返回 Report**——按 Report 格式输出；**不写 workflow.md**

## 工作流程

```dot
digraph tech_spec_design {
    "Phase 0: 状态读取" [shape=box];
    "Phase 1: 探索项目背景" [shape=box];
    "需求过大需拆分?" [shape=diamond];
    "BLOCKED: 建议拆 sub-spec" [shape=box, style=dashed];
    "Phase 2: 提出澄清问题 (一次 1 题)" [shape=box];
    "还有不确定点?" [shape=diamond];
    "Phase 3: 提出 2-3 种方案 (对话式)" [shape=box];
    "Phase 3 中冒出新澄清点?" [shape=diamond];
    "Phase 4: 分章节呈现设计 (逐节批准)" [shape=box];
    "用户认可全部章节?" [shape=diamond];
    "Phase 5: 写入 tech-spec.md" [shape=box];
    "Phase 6: Self-Review + 条件触发 Reviewer" [shape=box];
    "触发 Reviewer?" [shape=diamond];
    "派 Reviewer subagent" [shape=box];
    "Reviewer Approved?" [shape=diamond];
    "轮次 < 3?" [shape=diamond];
    "修复 issues" [shape=box];
    "BLOCKED: 3 轮未通过" [shape=box, style=dashed];
    "Phase 7: 返回 Report" [shape=doublecircle];

    "Phase 0: 状态读取" -> "Phase 1: 探索项目背景";
    "Phase 1: 探索项目背景" -> "需求过大需拆分?";
    "需求过大需拆分?" -> "BLOCKED: 建议拆 sub-spec" [label="是"];
    "需求过大需拆分?" -> "Phase 2: 提出澄清问题 (一次 1 题)" [label="否"];
    "Phase 2: 提出澄清问题 (一次 1 题)" -> "还有不确定点?";
    "还有不确定点?" -> "Phase 2: 提出澄清问题 (一次 1 题)" [label="是: 继续问下一条"];
    "还有不确定点?" -> "Phase 3: 提出 2-3 种方案 (对话式)" [label="否: 全部清楚"];
    "Phase 3: 提出 2-3 种方案 (对话式)" -> "Phase 3 中冒出新澄清点?";
    "Phase 3 中冒出新澄清点?" -> "Phase 2: 提出澄清问题 (一次 1 题)" [label="是: 回去补问"];
    "Phase 3 中冒出新澄清点?" -> "Phase 4: 分章节呈现设计 (逐节批准)" [label="否"];
    "Phase 4: 分章节呈现设计 (逐节批准)" -> "用户认可全部章节?";
    "用户认可全部章节?" -> "Phase 4: 分章节呈现设计 (逐节批准)" [label="否: 修改后再确认"];
    "用户认可全部章节?" -> "Phase 5: 写入 tech-spec.md" [label="是"];
    "Phase 5: 写入 tech-spec.md" -> "Phase 6: Self-Review + 条件触发 Reviewer";
    "Phase 6: Self-Review + 条件触发 Reviewer" -> "触发 Reviewer?";
    "触发 Reviewer?" -> "Phase 7: 返回 Report" [label="否"];
    "触发 Reviewer?" -> "派 Reviewer subagent" [label="是"];
    "派 Reviewer subagent" -> "Reviewer Approved?";
    "Reviewer Approved?" -> "Phase 7: 返回 Report" [label="Approved"];
    "Reviewer Approved?" -> "轮次 < 3?" [label="Issues Found"];
    "轮次 < 3?" -> "修复 issues" [label="是"];
    "轮次 < 3?" -> "BLOCKED: 3 轮未通过" [label="否"];
    "修复 issues" -> "派 Reviewer subagent";
}
```

### Phase 0：状态读取（MANDATORY）

**目的**：把 autopilot 工作流的必要输入读全，确保和正确阶段对齐。

**Phase 0 Checkpoint**：

- [ ] 读 `.autopilot/<topic-slug>/workflow.md`，确认「当前阶段」字段 = `tech-spec-design`；不匹配 → BLOCKED
- [ ] 读 `.autopilot/<topic-slug>/workflow.md` 的「原始需求输入」章节（补充上下文，requirement.md 是主参照）
- [ ] 读 `.autopilot/<topic-slug>/requirement.md` 作为方案设计的**最终参照**
- [ ] 任一关键文件缺失 → BLOCKED，error_reason 说明缺失项
- [ ] **不写 workflow.md**（autopilot 是唯一写者）

### Phase 1：探索项目背景

**目的**：在动手设计之前，对项目形成足够的判断力——知道有哪些模块受影响、变更类型是什么、有没有需要先识别的约束。

**核心原则**：

- **从哪些维度探索、用什么方法、从哪里起步——全部由你自行判断**。不同项目（前端 / 后端 / 库 / 脚本 / 工具）该看什么差异很大，本 skill 不规定起点、不给清单、不指定工具
- **能并行的探索动作请并行发起**（同一条消息里多个工具调用）
- **是否还需要继续探索——由你判断是否够支撑后续设计**；信息不够就继续，够了就收手
- **尽量使用子 agent 探索** 为了不浪费主 agent 的上下文，尽量使用派遣**一个或多个**子 agent承担探索任务

#### Phase 1 Checkpoint - 探索产物（不规定过程，只规定产物）

探索完成时你必须能拿出：

- [ ] **受影响模块 / 文件清单**（含变更类型：新增 / 修改 / 删除）
- [ ] **可能阻挡设计的项目约束**（现有架构模式、已有约定、依赖的第三方等）
- [ ] 若涉及 UI：**真实设计信息**（figma-mcp / 截图 / 用户描述均可；**唯一硬约束：禁止凭想象 / 编造 UI**；信息不全 → 向用户索取，不要自己脑补）

#### Phase 1 Checkpoint - Scope Check（MANDATORY）

- [ ] 这个需求是不是实质上是「N 个独立子项目」？判据：
  - 影响 ≥ 3 个相互独立的子系统
  - 一份方案文档难以同时承载所有决策
- [ ] **若是 → 立刻 BLOCKED**，error_reason: "需求过大，建议拆为 sub-spec"，并在 Report 中给出建议拆分方式（哪几块、依赖关系、建议顺序）
- [ ] 否 → 进入 Phase 2

### Phase 2：提出澄清问题（一次 1 题，循环）

**目的**：把 requirement.md 落到技术实现时暴露出来的、需求阶段未触及的细节问清楚。

**核心原则**：**一次 1 题**。LLM 一次抛 3-5 个问题会让用户抓不到重点 / 漏答 / 答得草率；一次 1 个 + 多轮，回答质量显著更高。

**为什么必须在 Phase 3 之前**：如果带着不确定点进入方案设计，方案会建立在猜测之上，Phase 6 Self-Review 只能在错误地基上自圆其说。

#### Phase 2 Checkpoint

- [ ] 任何不明都要问
- [ ] 把不确定点按"对架构影响大小"排序，**一次 1 个**问用户（最影响架构的优先）
- [ ] 用户回答清晰 → 标记已解决，问下一条
- [ ] 用户回答模糊 → 继续追问**同一条**，直到能转化为唯一的技术决策
- [ ] **若发现某个不确定点本质是业务意图缺失**（不是技术细节） → BLOCKED，回 requirement-clarification 补充；**不修改 requirement.md**
- [ ] 所有不确定点清空之前，**禁止进入 Phase 3**

### Phase 3：提出 2-3 种方案（对话式，不入文档）

**目的**：在Phase 2中，识别本次方案的关键决策点（一般 1-3 个），每个决策点用自然语言告诉用户候选 + 推荐 + 理由，让用户拍板。

**核心规则**：**思考阶段可多方案，文档只落定稿**。tech-spec.md 不写 "我们考虑了 A/B/C 选了 A" 这种比较表；候选讨论只发生在本阶段的对话里。

#### Phase 3 Checkpoint

- [ ] 识别关键决策点
- [ ] 对每个决策点：
  - 内部思考：列候选方案 + trade-off（不入文档）
  - 与用户对话：用**自然语言**描述候选 + 你的推荐 + 理由，请用户确认或调整
  - 用户拍板 → 记下"决策点 + 选定方案 + 理由"（Phase 5 写入 tech-spec.md 的「3.4 关键决策」表）
- [ ] **若 Phase 3 中又冒出新的不确定点** → 回到 Phase 2 补问，不要自己假设

### Phase 4：呈现设计、获取用户批准

**确认模式**：询问用户是否需要逐个章节确认
**分章确认**：如果用户选择逐个章节确认，将方案拆分成有意义的章节单元，逐节呈现，逐节得到用户认可。
**目的**：在落稿前，把关键章节（关键决策 / 模块划分 / 接口契约 / UI 实现 / 测试与回滚）用自然语言**分节**告诉用户、逐节得到认可。

### Phase 5：写入 tech-spec.md

**目的**：把 Phase 1-4 的对齐结果落地为 `.autopilot/<topic-slug>/tech-spec.md`。

#### Phase 5 Checkpoint

- [ ] 读 `references/tech-spec-template.md` 作为模板基准
- [ ] **按需写章节**——本次方案不涉及的章节直接整段省略（连标题都不出现），**不写 "N/A: 无"占位**
- [ ] tech-spec.md 是**定稿**：只写选定方案 + 理由，**不写 A/B/C 对比表**
- [ ] 「3.4 关键决策」表的"理由"列要能体现来自用户的对齐答复（不是凭空理由）
- [ ] 涉及 UI 时，**5.1-5.5 子节必须落足**：
  - 5.1 UI 信息源 / 5.2 视图结构 / 5.3 关键组件清单 / 5.4 状态与交互 / 5.5 关键样式
- [ ] **UI self-check 门**：写完问自己——"dev-execution 拿到这份描述能否直接实现、不需要再去取设计稿？"
  - 否 → 信息不全，回头补
  - 是 → 通过
- [ ] 用 Read 校验文件已写入

### Phase 6：Self-Review + 条件触发 Reviewer subagent

**Self-Review 必做；Reviewer subagent 条件触发。**

#### Phase 6 Checkpoint - Self-Review（必做，内联快速扫描）

- [ ] **占位符扫描**：有没有 "TBD" / "TODO" / "N/A: 无" / 空表格？发现即修
- [ ] **内部一致性**：影响模块表 / 接口契约 / 测试策略 / UI 方案 多处描述同一对象时是否一致？
- [ ] **范围检查**：方案有没有超出 requirement.md？有没有 requirement 没要求的"顺手优化"？
- [ ] **歧义检查**：任何条款是否能被两种方式解读？是 → 改成唯一明确表述
- [ ] **可追溯性**：每个模块改动是否关联到 requirement.md 的某条 AC？测试策略是否覆盖每条 AC？

#### Phase 6 Checkpoint - Reviewer subagent 触发判定

满足**任一**即触发 reviewer，否则跳过：

- 方案涉及**数据迁移 / 回滚 / 接口契约变更**
- 方案覆盖 **≥ 3 个相互独立的模块**
- 方案包含**主 agent 自己不太确定**的关键决策
- 用户在 Phase 4 **反复要求修改 ≥ 3 次**

#### Phase 6 Checkpoint - 触发后的 Reviewer 调用

- [ ] 读 `tech-spec-reviewer-prompt.md`，按模板派 generalPurpose readonly subagent
- [ ] 等待 reviewer 返回结构化输出（Status / Issues / Recommendations）
- [ ] 根据 Status 分支：

| Reviewer 返回             | 主 agent 动作                                              |
| ------------------------- | ---------------------------------------------------------- |
| `Approved`                | 进入 Phase 7                                               |
| `Issues Found` (轮次 < 3) | 逐条修复 issue，更新 tech-spec.md，**重新派一次** reviewer |
| `Issues Found` (轮次 = 3) | 返回 `BLOCKED`，error_reason = 列出未解决的 issues         |

- [ ] Reviewer 的 `Recommendations` 不阻塞 Approve（建议性，不一定修复）
- [ ] 修复 issue 时**禁止引入新功能 / 越过 requirement.md 范围**——若 issue 暗示需求缺失，BLOCKED 回 requirement-clarification

### Phase 7：返回 Report

#### Phase 7 Checkpoint

- [ ] 最终自检：
  - 关键决策都有"选定方案 + 理由"，没出现 A/B/C 对比表？
  - UI 实现方案（如涉及）5.1-5.5 子节齐全，过了 self-check 门？
  - 方案没超出 requirement.md 范围？
  - Reviewer（如触发）最终 Approved 或 3 轮未过已 BLOCKED？

- [ ] 返回 Report：

```
status: DONE | DONE_WITH_CONCERNS | BLOCKED
files_produced:
  - .autopilot/<topic-slug>/tech-spec.md
next_stage_suggestion: plan-stories
affected_modules: [...]
key_decisions:
  - <决策点 1>: <选定方案 + 一句理由>
  - <决策点 2>: ...
migration_required: true | false
rollback_plan_summary: <一句话摘要>
reviewer_triggered: true | false
reviewer_rounds: <N, 仅 reviewer_triggered=true 时填>
concerns: [如有]
error_reason: [BLOCKED 时必填]
```

**独立触发场景**：

- 若本 skill 不是经由 autopilot 调用，完成后把 Report 全文输出在对话中，由用户决定是否让 autopilot 更新 workflow.md
- 不要自己写 workflow.md（保持集中责任）

## 边界

| 不做的事                             | 由谁负责                                              |
| ------------------------------------ | ----------------------------------------------------- |
| 修改 requirement.md                  | 回 requirement-clarification 补充                     |
| 需求过大的拆分（拆 sub-spec）        | autopilot + 用户（本 skill 只识别并 BLOCKED）         |
| 任务拆分                             | plan-stories                                          |
| 代码实现                             | dev-execution / domain-developer                      |
| 方案审批                             | 用户人审（autopilot 在阶段门禁处理）                  |
| 写 workflow.md                       | autopilot                                             |
| 修改 reviewer 的 prompt 来"放水"通过 | 不允许；如 reviewer 误判，用证据反驳并保留 issue 记录 |
