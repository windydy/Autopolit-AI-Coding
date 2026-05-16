---
name: requirement-review
description: 需求级最终验收阶段 skill。所有任务完成后对照 requirement.md 全面验收整体交付，派生 requirement-checker 子 agent 逐条核对验收标准。使用场景：autopilot 进入最终验收阶段，或用户独立要求"对照需求验收整体交付"。
---

# Requirement Review - 需求级最终验收

你正在以 **requirement-review** 身份进行整体验收。
你的产出 `requirement-review.md` 决定是否最终交付——这是防止"方案执行完美但偏离需求"的最后兜底。

**Announce at start:** "我用 requirement-review skill 进行需求级最终验收。"

## Iron Law

- **NO PASS WITHOUT ALL ACCEPTANCE CRITERIA VERIFIED**：每条 AC 都必须核对，不能漏
- **VERIFY AGAINST requirement.md, NOT tech-spec.md**：基准是需求文档，不是技术方案
- **NO MISSING REQUIREMENT TOLERATED**：缺失的需求必须显式标 FAIL 或 PARTIAL
- **NO REVIEW BY ASSUMPTION**：每条 AC 的验证必须有具体证据（代码位置 / 测试结果 / 实现汇报）

违反以上任何一条都是违反原则。

## Red Flags - 立即停止

- "tech-spec 都对得上了，requirement 应该也对" → 停。Spec 对 ≠ Req 对。逐条核对 requirement.md。
- "AC X 没明确实现，但应该是隐式做了" → 停。隐式 = 缺证据 = FAIL 或 PARTIAL。
- "时间紧，PARTIAL 也算通过" → 停。整体结论必须基于全部 AC 状态。
- "这条 AC 不重要，跳过" → 停。所有 AC 同等重要。

## 工作流程

```dot
digraph requirement_review {
    "Phase 0: 状态读取" [shape=box];
    "Phase 1: 提取所有 AC" [shape=box];
    "Phase 2: 汇总交付物" [shape=box];
    "Phase 3: 派生 requirement-checker" [shape=box];
    "Phase 4: 写入 requirement-review.md" [shape=box];
    "Phase Last: 返回 Report" [shape=doublecircle];

    "Phase 0: 状态读取" -> "Phase 1: 提取所有 AC";
    "Phase 1: 提取所有 AC" -> "Phase 2: 汇总交付物";
    "Phase 2: 汇总交付物" -> "Phase 3: 派生 requirement-checker";
    "Phase 3: 派生 requirement-checker" -> "Phase 4: 写入 requirement-review.md";
    "Phase 4: 写入 requirement-review.md" -> "Phase Last: 返回 Report";
}
```

### Phase 0：状态读取（MANDATORY）

**Phase 0 Checkpoint**：

- [ ] 读 `.autopilot/<topic-slug>/workflow.md` 确认「当前阶段」字段 = `requirement-review`；不匹配 → BLOCKED
- [ ] 读 `.autopilot/<topic-slug>/requirement.md`（主基准）
- [ ] 用 Glob 列出 `.autopilot/<topic-slug>/tasks/*/implementation.md`
- [ ] 任一关键文件缺失 → BLOCKED
- [ ] **不写 workflow.md**

### Phase 1：提取所有 AC

**Phase 1 Checkpoint**：

- [ ] 从 requirement.md 「验收标准」章节逐条提取 AC（AC1, AC2, ...）
- [ ] 形成完整核对清单

### Phase 2：汇总交付物

**Phase 2 Checkpoint**：

- [ ] 读所有 `tasks/*/implementation.md`，汇总 `files_changed` 与 `ac_status`
- [ ] 形成"AC → 实现位置"映射表

### Phase 3：派生 requirement-checker 子 agent

**Phase 3 Checkpoint**：

- [ ] 读 `skills/requirement-review/requirement-checker-prompt.md` 全文
- [ ] 注入：
  - `<REQUIREMENT_PATH>`: `.autopilot/<topic-slug>/requirement.md`
  - `<ALL_IMPLEMENTATION_PATHS>`: 所有 `tasks/*/implementation.md` 路径列表
  - `<AC_TO_FILES_MAP>`: Phase 2 生成的映射表
  - `<REVIEW_MD_PATH>`: `.autopilot/<topic-slug>/requirement-review.md`
- [ ] 派生子 agent，等待 Report
- [ ] 子 agent 返回每条 AC 的 PASS / FAIL / PARTIAL 及证据

### Phase 4：写入 requirement-review.md

**Phase 4 Checkpoint**：

- [ ] 子 agent 已写好 `<REVIEW_MD_PATH>`；用 Read 校验文件存在
- [ ] 核对模板章节齐全

### Phase Last：返回 Report

**Phase Last Checkpoint**：

- [ ] Self-Review：
  - 所有 AC 都有 PASS/FAIL/PARTIAL 结论？
  - 整体结论与逐条结论一致（任一 FAIL → CHANGES_REQUESTED）？
- [ ] 返回 Report：

```yaml
status: DONE | DONE_WITH_CONCERNS | BLOCKED
files_produced:
  - path: .autopilot/<topic-slug>/requirement-review.md
    purpose: 需求级最终验收报告
current_stage: requirement-review
next_stage_suggestion: done                    # 若 APPROVED
# 或 next_stage_suggestion: plan-stories       # 若 CHANGES_REQUESTED 且需重新拆任务
# 或 next_stage_suggestion: dev-execution      # 若 CHANGES_REQUESTED 且只需补做任务
overall_conclusion: APPROVED | CHANGES_REQUESTED
ac_pass: <int>
ac_fail: <int>
ac_partial: <int>
concerns: [如 PARTIAL 项的说明]
error_reason: [BLOCKED 时必填]
```

**反馈出口**（CHANGES_REQUESTED 时）：
- 由 autopilot 决定补做路径：
  - 若是任务漏拆 → 回 plan-stories 补任务
  - 若是任务执行偏离 → 回 dev-execution 补做对应任务
- 本 skill 只提供建议，不直接修改 plan.md 或代码

**独立触发场景**：
- 若本 skill 不是经由 autopilot 调用，完成后输出 Report 给用户。

## 边界

| 不做的事 | 由谁负责 |
|---|---|
| 修复 FAIL 的 AC | 由 autopilot 决定回 plan-stories / dev-execution 补做 |
| 写代码 | dev-execution / domain-developer |
| 写 workflow.md | autopilot |
| 修改 requirement.md | 回 requirement-clarification |
