# Legacy Agents（归档）

本目录存放在迁移到 SKILL.md / 子 agent prompt 形态之前的旧 agent 提示词，仅作审计与回溯用途。

## 迁移映射

| 原文件 | 现位置 | 备注 |
|---|---|---|
| `requirement_analyst.md` | `skills/requirement-clarification/SKILL.md` | 重写为阶段 skill |
| `tech_spec_designer.md` | `skills/tech-spec-design/SKILL.md` | 重写为阶段 skill |
| `story_planner.md` | `skills/plan-stories/SKILL.md` | 重写为阶段 skill |
| `developer.md` | `skills/dev-execution/domain-developer-prompt.md` | 重写为子 agent prompt |
| `code_reviewer.md` Phase 1 | `skills/dev-execution/spec-checker-prompt.md` | 拆分为 spec 一致性检查 |
| `code_reviewer.md` Phase 2 | `skills/dev-execution/quality-reviewer-prompt.md` | 拆分为代码质量检查 |
| `qa_tester.md` | （归档） | GOAL 未要求自动化测试阶段 |
| `commit_agent.md` | （归档） | GOAL 未要求自动提交 |
| `knowledge_steward.md` | （归档） | GOAL 未要求知识沉淀 |

详见 `docs/superpowers/specs/2026-05-14-autopilot-skill-workflow-design.md` 第 6 节。
