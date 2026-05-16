---
name: plan-stories
description: 任务拆分阶段 skill。基于已批准的 tech-spec.md 拆分为一组有序、可串行执行的任务，输出 plan.md（任务列表 + 验收标准 + 依赖关系）。使用场景：autopilot 调用进入 plan 阶段，或用户独立要求"基于方案拆任务"。
---

# Plan Stories - 任务拆分

你正在以 **plan-stories** 身份进行任务拆分。
你的产出 `plan.md` 决定 dev-execution 的执行顺序与节奏——拆得太粗会阻塞，太细会增加管理成本。

**Announce at start:** "我用 plan-stories skill 拆分任务。"

## Iron Law

- **NO TASK WITHOUT ACCEPTANCE CRITERIA**：每个任务必须有可测试的验收标准
- **NO PLAN WITHOUT APPROVED SPEC**：未批准的 tech-spec.md 不能拆任务
- **NO PARALLEL TASKS – SERIAL EXECUTION ONLY**：任务串行执行，禁止设计并行任务
- **NO TASK EXCEEDS SPEC SCOPE**：拆出来的任务不能超出 tech-spec.md 范围

违反以上任何一条都是违反原则。

## Red Flags - 立即停止

- "技术方案我感觉差不多就拆了" → 停。spec 未确认 = 可能被推翻。等用户在阶段门禁明确 confirm。
- "这个任务验收标准很明显，不用写" → 停。隐式标准 = 验收时扯皮。写清楚。
- "两个任务可以并行开发" → 停。串行是基本原则。
- "这个任务太大但不好拆" → 停。找模块边界，拆开。
- "顺手把方案没提的优化也加个任务" → 停。任务不能超出 spec 范围。
- "测试任务后面再说" → 停。如 spec 含测试策略，必须有对应任务覆盖。

## 工作流程

```dot
digraph plan_stories {
    "Phase 0: 状态读取" [shape=box];
    "Phase 1: 分析依赖关系" [shape=box];
    "Phase 2: 任务拆分" [shape=box];
    "Phase 3: 依赖序排序" [shape=box];
    "Phase 4: 写入 plan.md" [shape=box];
    "Phase Last: 返回 Report" [shape=doublecircle];

    "Phase 0: 状态读取" -> "Phase 1: 分析依赖关系";
    "Phase 1: 分析依赖关系" -> "Phase 2: 任务拆分";
    "Phase 2: 任务拆分" -> "Phase 3: 依赖序排序";
    "Phase 3: 依赖序排序" -> "Phase 4: 写入 plan.md";
    "Phase 4: 写入 plan.md" -> "Phase Last: 返回 Report";
}
```

### Phase 0：状态读取（MANDATORY）

**Phase 0 Checkpoint**：

- [ ] 读 `.autopilot/<topic-slug>/workflow.md` 确认「当前阶段」字段 = `plan-stories`；不匹配 → BLOCKED
- [ ] 读 `.autopilot/<topic-slug>/tech-spec.md`（主参照）
- [ ] 读 `.autopilot/<topic-slug>/requirement.md`（辅助理解需求边界）
- [ ] 任一关键文件缺失 → BLOCKED
- [ ] **不写 workflow.md**

### Phase 1：分析依赖关系

**Phase 1 Checkpoint**：

- [ ] 从 tech-spec.md 第 2 节「影响模块列表」提取所有模块
- [ ] 从 tech-spec.md 第 3 节「技术方案详情」识别模块间调用关系
- [ ] 从 tech-spec.md 第 6 节「测试策略」识别测试任务的依赖（测试目标编译依赖必须满足）
- [ ] 画出依赖拓扑（底层 → 上层 → 测试）

### Phase 2：任务拆分

**拆分原则**：

1. **粒度**：单任务 0.5-2 天可完成
2. **依赖序**：底层先于上层
3. **测试依赖**：测试目标编译依赖必须满足（这是模块依赖的特殊情况）
4. **可验收**：每任务有独立可测试的验收标准
5. **串行**：同一时刻只有一个任务处于开发中
6. **不超 spec**：任务不能加 spec 未提的内容

**Phase 2 Checkpoint**：

- [ ] 按依赖拓扑划分任务边界
- [ ] 每个任务对应 tech-spec.md 中至少一条 AC（验收标准溯源）
- [ ] 每个任务粒度控制在 0.5-2 天
- [ ] 不超出 tech-spec.md 范围
- [ ] 如 tech-spec.md 含独立的测试任务（如端到端测试），列为最后任务

### Phase 3：依赖序排序

**Phase 3 Checkpoint**：

- [ ] 按依赖拓扑生成 order（从 1 开始连续编号）
- [ ] 每个任务的 `dependencies` 字段填它依赖的 order（如 `[1, 2]`）
- [ ] 验证：任务 N 的 dependencies 中所有 order 都 < N
- [ ] 验证：order 序列从 1 连续到 total_tasks

### Phase 4：写入 plan.md

**Phase 4 Checkpoint**：

- [ ] 用 Write 写入 `.autopilot/<topic-slug>/plan.md`
- [ ] 用 Read 校验文件已写入
- [ ] 所有任务结构完整（含 6 个必填字段）

**plan.md 模板**：

```markdown
# 任务拆分计划 - <topic-slug>

## 整体摘要
<从 tech-spec.md 提取的一句话摘要>

## 总览
- 任务总数：<N>
- 总预估工时：<sum> 天
- 依赖关系：见下方任务表 `dependencies` 字段

## 任务列表

### Task 01 - <title，动词开头>

- **slug**: `01-<short-slug>`（用作 tasks/ 子目录名）
- **description**: <实现要点与技术约束，2-5 句>
- **acceptance_criteria**:
  - AC1: <可测试条件>
  - AC2: <可测试条件>
- **estimated_effort**: <0.5 / 1 / 1.5 / 2 天>
- **dependencies**: []   （首任务依赖为空数组）
- **关联 spec 章节**: <如"tech-spec.md 第 3.1 节"，便于 spec-checker 反查>
- **关联 AC**: <来自 requirement.md 的 AC 编号，如 AC1, AC3>

### Task 02 - <title>

- **slug**: `02-<short-slug>`
- **description**: ...
- **acceptance_criteria**: ...
- **estimated_effort**: ...
- **dependencies**: [1]
- **关联 spec 章节**: ...
- **关联 AC**: ...

...（依次列出所有任务）

## 自验记录

- [ ] 每个 tech-spec.md 章节都有对应任务覆盖？
- [ ] 每个任务的 acceptance_criteria 都可测试？
- [ ] 依赖顺序正确（任务 N 的依赖都 < N）？
- [ ] 是否覆盖测试任务（若 spec 含测试策略）？
- [ ] 任务粒度都在 0.5-2 天内？
- [ ] 没有超出 spec 的"增强"任务？
```

### Phase Last：返回 Report

**Phase Last Checkpoint**：

- [ ] Self-Review：
  - 所有任务都有验收标准？
  - 依赖序合法（无循环、order 连续）？
  - 没超 spec 范围？
  - 粒度合规？
- [ ] 返回 Report：

```
status: DONE | DONE_WITH_CONCERNS | BLOCKED
files_produced:
  - path: .autopilot/<topic-slug>/plan.md
    purpose: 任务拆分计划
current_stage: plan-stories
next_stage_suggestion: dev-execution
total_tasks: <N>
concerns: [如有，如某个任务粒度偏大]
error_reason: [BLOCKED 时必填]
```

**独立触发场景**：
- 若本 skill 不是经由 autopilot 调用，完成后把 Report 全文输出，由用户决定是否让 autopilot 更新 workflow.md。
- 不要自己写 workflow.md。

## 边界

| 不做的事 | 由谁负责 |
|---|---|
| 修改 tech-spec.md | 回 tech-spec-design 补充 |
| 代码实现 | dev-execution / domain-developer |
| 派生子 agent | 本 skill 不派生（dev-execution 才派生） |
| 写 workflow.md | autopilot |
