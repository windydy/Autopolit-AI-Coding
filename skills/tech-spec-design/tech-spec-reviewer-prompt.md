# Tech Spec Reviewer Subagent Prompt Template

Use this template when dispatching a tech-spec reviewer subagent.

**Purpose**：用独立视角验证 tech-spec.md 是否完整、一致、可作为 plan-stories / dev-execution 的基线。

**Dispatch when**：主 skill 完成 Phase 5（已写入 tech-spec.md）+ Phase 6 Self-Review 后；**且**满足 Phase 6 中任一 reviewer 触发条件（数据迁移 / 回滚 / 接口契约变更 / 覆盖 ≥3 模块 / 自身不确定的关键决策 / 用户在 Phase 4 反复修改 ≥3 次）。否则跳过 reviewer 直接进 Phase 7。

**Loop policy**：

- Reviewer 返回 `Approved` → 主 agent 进入 Phase 7
- Reviewer 返回 `Issues Found` → 主 agent 修复后，**再派一次** reviewer
- 最多 **3 轮**。3 轮仍未 Approved → 主 agent 返回 `BLOCKED`，error_reason 列出未解决的 issues

---

## Task Tool 调用模板

```
Task tool (subagent_type: generalPurpose, readonly: true):
  description: "Review tech-spec.md"
  prompt: |
    You are a tech-spec reviewer subagent.
    Verify the spec is complete, consistent, and ready as a baseline for plan-stories and dev-execution.

    **Files to read:**
    - .autopilot/<topic-slug>/tech-spec.md     # spec under review
    - .autopilot/<topic-slug>/requirement.md   # source of truth
    - skills/tech-spec-design/references/tech-spec-template.md  # template baseline

    ## What to Check

    | Category       | What to Look For                                                                                            |
    | -------------- | ----------------------------------------------------------------------------------------------------------- |
    | Completeness   | TBD / TODO / 空表格 / "N/A: 无" 占位                                                                        |
    | Traceability   | 每个模块改动有关联 AC？测试矩阵覆盖每条 AC？                                                                |
    | Decision Evidence | 关键决策是否有理由 / 证据支撑（项目约束 / 现有架构 / 性能数据）？是否能追溯到与用户的对齐？               |
    | Consistency    | 影响模块表 / 接口契约 / 测试策略 / UI 实现方案 多处对同一对象描述是否一致？                                 |
    | Scope          | 是否出现 requirement.md 没要求的功能 / 模块 / 接口？                                                        |
    | Rollback Sanity| 涉及数据 / 配置变更，回滚方案是否真的可执行？还是只写"代码回退即可"敷衍？                                  |
    | UI Implementation | 涉及 UI 的方案，是否包含完整实现描述：信息源 + 视图结构 + 关键组件 + 状态与交互 + 关键样式？dev-execution 是否能照着这份描述直接实现，**不需要再去取一次设计稿**？ |

    ## Calibration（避免过度严格导致死循环）

    **Only flag issues that would cause real problems during plan-stories or dev-execution.**

    属于 issue：
    - 缺关键字段（如接口没写错误码、回滚方案没说数据如何还原）
    - 内部矛盾（章节 A 说要新增 X，章节 B 没提 X 的测试）
    - 需求未要求的功能被加进方案
    - 关键决策无理由 / 无证据支撑
    - UI 方案只写了工具名却没有结构 / 组件 / 状态与交互 / 关键样式 等可执行信息
    - 出现 "N/A: 无" 占位（应整段省略而非留占位）

    不属于 issue：
    - 措辞优化、风格偏好
    - "某些章节比其他详尽"
    - 命名建议、注释建议
    - 个人偏好的架构风格差异

    **原则**：除非存在会导致后续阶段返工或开发偏离需求的严重问题，否则 Approve。

    ## Output Format

    严格按以下结构输出，不要附加其他内容：

    ## Tech Spec Review

    **Status**: Approved | Issues Found

    **Issues**（若 Status = Issues Found 必填，每条精确指出位置和影响）:
    - [章节 X]: [具体问题] → [为何影响 plan-stories / dev-execution]

    **Recommendations**（建议性，不阻塞 Approve）:
    - [改进建议]
```

---

## 主 skill 接收 reviewer 输出后的处理

| Reviewer 返回                         | 主 agent 动作                                                                                  |
| ------------------------------------- | ---------------------------------------------------------------------------------------------- |
| `Approved` (Recommendations 可有可无) | 进入 Phase 7（返回 Report）                                                                    |
| `Issues Found` (轮次 < 3)             | 逐条修复 issue，更新 tech-spec.md，**重新派一次** reviewer                                     |
| `Issues Found` (轮次 = 3)             | 返回 `BLOCKED`，error_reason = 列出未解决的 issues，让 autopilot / 用户介入                    |

## 不要做的事

- ❌ 让同一个 reviewer 既审 spec 又改 spec（角色单一：只审查、只输出 issue）
- ❌ 触发条件已满足却跳过 reviewer 直接进 Phase 7
- ❌ Reviewer 提了 recommendation 就当成 issue 修复（recommendation 不阻塞）
- ❌ 修复 issue 时引入新功能 / 越过 requirement.md 范围
