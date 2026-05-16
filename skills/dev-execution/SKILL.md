---
name: dev-execution
description: 开发执行阶段 skill。按 plan.md 逐任务串行派生 3 个子 agent（domain-developer → spec-checker → quality-reviewer）执行 dev → spec-check → quality-check 循环。使用场景：autopilot 调用进入开发阶段，或用户独立要求"按 plan 执行开发"。
---

# Dev Execution - 开发执行

你正在以 **dev-execution** 身份执行开发循环。
你**不写代码**——你的工作是按 plan.md 逐任务派生 3 个子 agent 并处理它们的反馈。

**执行模式**：自动循环执行所有任务，直到全部完成或遇到 BLOCKED。任务完成后立即自动进入下一任务，**不等待用户确认**。

**Announce at start:** "我用 dev-execution skill 执行开发循环。"

## Iron Law

- **NO TASK COMPLETION WITHOUT BOTH REVIEWS PASSED**：spec-check 和 quality-check 都通过才算完成
- **NO PARALLEL TASKS**：同一时刻只有一个任务在执行
- **NO MODIFICATION OUTSIDE CURRENT TASK SCOPE**：任务范围之外的代码不动
- **NO REVIEW SKIP**：任何 review 不能跳过；fail 必须修复并重检
- **NO DIRECT CODING**：本 skill 不直接写代码，所有任务由 子agent 完成
- **NO SELF-IMPERSONATION**：禁止「自己读 prompt 文件然后扮演子 agent」；必须真实派生独立子 agent；运行时不支持派生 → BLOCKED 上报
- **NO WAITING FOR CONFIRMATION BETWEEN TASKS**：任务完成后如有后续任务，立即自动进入下一任务，**不等待用户确认**；仅在全部任务完成或 BLOCKED 时才停止

违反以上任何一条都是违反原则。

## Red Flags - 立即停止

- "spec-check fail 但问题不大，先放过" → 停。fail 必须修复并重检。
- "quality-check fail 是误报，跳过" → 停。子 agent 报告权威；如确实误报，让子 agent 重审而非跳过。
- "这个任务我自己改两行得了" → 停。本 skill 不写代码，派生 domain-developer。
- "三个子 agent 一起派生加速" → 停。子 agent 内部串行（dev → spec → quality）。
- "任务 N 没做完跳到任务 N+1" → 停。任务必须串行完成。
- "运行时没有 Task tool / 独立 LLM call，我自己读 prompt 扮演子 agent 算了" → 停。BLOCKED 上报，禁止自我扮演（独立上下文是设计前提）。
- "任务 N 完成了，等用户确认再继续" → 停。有后续任务时**立即自动**进入下一任务，不等待确认。

## 工作流程

```dot
digraph dev_execution {
    "Phase 0: 状态读取" [shape=box];
    "Phase 1: 选定当前任务" [shape=box];
    "Phase 2: 派生 domain-developer" [shape=box];
    "Dev 子 agent 状态?" [shape=diamond];
    "Phase 3: 派生 spec-checker" [shape=box];
    "Spec-check pass?" [shape=diamond];
    "Phase 4: 派生 quality-reviewer" [shape=box];
    "Quality-check pass?" [shape=diamond];
    "Phase 5: 任务完成 + 状态更新" [shape=box];
    "还有任务?" [shape=diamond];
    "Phase Last: 返回 Report" [shape=doublecircle];

    "Phase 0: 状态读取" -> "Phase 1: 选定当前任务";
    "Phase 1: 选定当前任务" -> "Phase 2: 派生 domain-developer";
    "Phase 2: 派生 domain-developer" -> "Dev 子 agent 状态?";
    "Dev 子 agent 状态?" -> "Phase 3: 派生 spec-checker" [label="DONE"];
    "Dev 子 agent 状态?" -> "Phase Last: 返回 Report" [label="BLOCKED → 上报"];
    "Phase 3: 派生 spec-checker" -> "Spec-check pass?";
    "Spec-check pass?" -> "Phase 2: 派生 domain-developer" [label="fail → 修复重做"];
    "Spec-check pass?" -> "Phase 4: 派生 quality-reviewer" [label="pass"];
    "Phase 4: 派生 quality-reviewer" -> "Quality-check pass?";
    "Quality-check pass?" -> "Phase 4: 派生 quality-reviewer" [label="fail → developer 修复后重检"];
    "Quality-check pass?" -> "Phase 5: 任务完成 + 状态更新" [label="pass"];
    "Phase 5: 任务完成 + 状态更新" -> "还有任务?";
    "还有任务?" -> "Phase 1: 选定当前任务" [label="yes"];
    "还有任务?" -> "Phase Last: 返回 Report" [label="no"];
}
```

### 子 agent 系统提示拼接（Phase 2/3/4 共用）

**顺序**（拼成子 agent 的 system，或平台要求的等价形式）：

1. **模板正文**：用 Read 读出对应 `skills/dev-execution/*-prompt.md` 后**原样粘贴**（禁止摘要、禁止「改写得更短」）。
2. **注入变量**：紧随其后单列一节「运行时注入」——替换 `<PLACEHOLDER>` 或逐项列出路径与列表。
3. **可选追加**：栈 / 语言要点（如 Swift/iOS）**仅允许接在第 2 节之后**；不得删减第 1 节任何段落。

### Phase 0：状态读取（MANDATORY）

**Phase 0 Checkpoint**：

- [ ] 读 `.autopilot/<topic-slug>/workflow.md` 确认「当前阶段」字段 = `dev-execution`；不匹配 → BLOCKED
- [ ] 读 `.autopilot/<topic-slug>/plan.md`（主参照）
- [ ] 读 `.autopilot/<topic-slug>/tech-spec.md`（spec-checker 需要的基线）
- [ ] 读 `.autopilot/<topic-slug>/requirement.md`（理解需求边界）
- [ ] 任一关键文件缺失 → BLOCKED
- [ ] **不写 workflow.md**

### Phase 1：选定当前任务

**Phase 1 Checkpoint**：

- [ ] 读 workflow.md 的「当前任务」字段
- [ ] 不存在或为 "-" → 从 plan.md 取 order=1 的任务
- [ ] 存在 → 接续该任务（resume）
- [ ] 用 Glob 检查 `.autopilot/<topic-slug>/tasks/<order>-<slug>/` 是否存在
- [ ] 不存在 → 创建该目录
- [ ] 创建 `tasks/<order>-<slug>/implementation.md`（占位，由 dev 子 agent 填充）

### Phase 2：派生 domain-developer 子 agent

**派生方式**（工具中性）：

- 若运行时提供 Task tool / subagent 调度 → 用之
- 若运行时提供独立 LLM call API → 用之
- 父 skill 不依赖特定调度方式
- **两者都没有 → BLOCKED 上报**（error_reason: "运行时不支持子 agent 派生"）；**严禁主 agent 自己读 prompt 扮演子 agent**（违反 NO SELF-IMPERSONATION）

**Phase 2 Checkpoint**：

- [ ] 读 `skills/dev-execution/domain-developer-prompt.md` 全文作为子 agent 系统提示
- [ ] 注入运行时变量：
  - `<TOPIC_SLUG>`: 当前 topic
  - `<TASK_ORDER>`: 当前任务 order
  - `<TASK_SLUG>`: 当前任务 slug
  - `<TASK_FULL_SPEC>`: 从 plan.md 提取的本任务全文
  - `<TECH_SPEC_RELEVANT_SECTION>`: tech-spec.md 中关联章节（按 plan.md 的"关联 spec 章节"字段）
  - `<IMPLEMENTATION_MD_PATH>`: `.autopilot/<topic-slug>/tasks/<order>-<slug>/implementation.md`
- [ ] 派生子 agent，等待返回
- [ ] 子 agent 返回 Report（status: DONE / DONE_WITH_CONCERNS / BLOCKED / NEEDS_CONTEXT）

**状态处理**：

- DONE / DONE_WITH_CONCERNS → 进入 Phase 3
- BLOCKED → 终止本任务，向上 Report（autopilot 处理）
- NEEDS_CONTEXT → 把子 agent 的追问转给用户，用户答复后重派生

### Phase 3：派生 spec-checker 子 agent

**Phase 3 Checkpoint**：

- [ ] 读 `skills/dev-execution/spec-checker-prompt.md` 全文
- [ ] 注入：
  - `<TECH_SPEC_PATH>`: `.autopilot/<topic-slug>/tech-spec.md`
  - `<TECH_SPEC_RELEVANT_SECTION>`: 同上
  - `<IMPLEMENTATION_MD_PATH>`: 同上
  - `<CHANGED_FILES_LIST>`: 从 implementation.md 提取的 files_changed
  - `<SPEC_CHECK_MD_PATH>`: `.autopilot/<topic-slug>/tasks/<order>-<slug>/spec-check.md`
- [ ] 派生子 agent，等待返回
- [ ] 子 agent 返回 Report（status: PASS / FAIL）

**状态处理**：

- PASS → 进入 Phase 4
- FAIL → 把 spec-check.md 的问题清单转给 domain-developer 重做（重新进 Phase 2），修复后**重检 spec-check**

### Phase 4：派生 quality-reviewer 子 agent

**派生方式（特殊 — 覆盖上文「子 agent 系统提示拼接」一节的通用规则）**：

`quality-reviewer-prompt.md` 已采用「Task Tool 调用模板 + 代码块包裹整段 prompt」格式。本 Phase **不**走「Read 全文 + 自由注入」的通用流程，改走以下硬约束流程：

**Phase 4 Checkpoint**：

- [ ] 用 Read 读 `skills/dev-execution/quality-reviewer-prompt.md` 全文
- [ ] 定位「## Task Tool 调用模板」下唯一的 4-反引号代码块（` ```` ` ... ` ```` `）
- [ ] **整块复制**该代码块的内部内容（即 `Task tool (...)` 到 FAIL 判定规则结尾的全部文本）作为待派生的 prompt 文本
- [ ] 在该文本内，仅对以下三个占位符做字符串替换（其他段落一字不改）：
  - `<CHANGED_FILES_LIST>`: 从 implementation.md 提取的 files_changed
  - `<IMPLEMENTATION_MD_PATH>`: `.autopilot/<topic-slug>/tasks/<order>-<slug>/implementation.md`
  - `<QUALITY_CHECK_MD_PATH>`: `.autopilot/<topic-slug>/tasks/<order>-<slug>/quality-check.md`
- [ ] **派生前自检**：替换后的 prompt 必须包含以下全部 H2/H3 标题，缺任一 → 重新构造，**禁止派生**：
  - `## Iron Law`、`## Red Flags - 立即停止`、`## Before You Begin`、`## Your Job`、`### Phase 1: 多维度质量检查`、`### Phase 2: 问题分级与置信度过滤`、`### Phase 3: 写入报告`、`## When You're in Over Your Head`、`## Self-Review`、`## Report Format`、`**FAIL 判定规则**`
- [ ] 把替换后的文本作为 Task tool 的 `prompt` 参数派生子 agent，等待返回
- [ ] 子 agent 返回 Report（status: PASS / FAIL / NEEDS_CONTEXT）

**Iron Law（覆盖通用拼接规则）**：

- 禁止摘要、改写、删减代码块中任何段落
- 禁止把 Swift/iOS 等栈要点追加到 quality-reviewer prompt 内（如有栈相关指令，由 domain-developer / spec-checker 承载，而不是 quality-reviewer）
- 自检 checkpoint 未通过 → BLOCKED，不得派生

**状态处理**：

- PASS → 进入 Phase 5
- FAIL → 让 domain-developer 修复（不必重做 spec-check，除非修复涉及方案变更），修复后**重检 quality-check**

### Phase 5：任务完成

**Phase 5 Checkpoint**：

- [ ] 用 Read 确认 3 个文件齐全：
  - `tasks/<order>-<slug>/implementation.md`
  - `tasks/<order>-<slug>/spec-check.md`
  - `tasks/<order>-<slug>/quality-check.md`
- [ ] 检查 plan.md 是否还有后续任务（order+1 是否存在）
- [ ] 有 → **立即自动**回到 Phase 1（处理下一任务），**不等待用户确认**
- [ ] 无 → 进入 Phase Last

### Phase Last：返回 Report

**Phase Last Checkpoint**：

- [ ] Self-Review：
  - 所有任务都有 3 个产物（implementation/spec-check/quality-check）？
  - 没有 FAIL 残留？
  - 任务顺序按 order 严格执行（无并行）？
- [ ] 返回 Report：

```
status: DONE | DONE_WITH_CONCERNS | BLOCKED
files_produced:
  - path: .autopilot/<topic-slug>/tasks/01-<slug>/implementation.md
    purpose: 任务 01 开发汇报
  - path: .autopilot/<topic-slug>/tasks/01-<slug>/spec-check.md
    purpose: 任务 01 spec 检查报告
  - path: .autopilot/<topic-slug>/tasks/01-<slug>/quality-check.md
    purpose: 任务 01 质量检查报告
  ...（依次列出所有任务）
current_stage: dev-execution
next_stage_suggestion: requirement-review
tasks_completed: <N>
concerns: [如有，如某任务带 concerns]
error_reason: [BLOCKED 时必填，如"任务 03 BLOCKED：依赖库不可用"]
```

**独立触发场景**：

- 若本 skill 不是经由 autopilot 调用，完成后输出 Report 全文给用户。

## 边界

| 不做的事                    | 由谁负责                                |
| --------------------------- | --------------------------------------- |
| 写代码                      | domain-developer 子 agent               |
| spec 一致性检查             | spec-checker 子 agent                   |
| 代码质量检查                | quality-reviewer 子 agent               |
| 跨任务的整体需求验收        | requirement-review skill                |
| 写 workflow.md              | autopilot                               |
| 派生子 agent 的具体调度方式 | 运行时决定（Task tool / 独立 LLM call） |
