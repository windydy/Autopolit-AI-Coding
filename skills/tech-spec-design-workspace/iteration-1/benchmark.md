# Benchmark - tech-spec-design (iteration-1)

| Eval | with_skill | without_skill | 判别力 |
|------|------------|---------------|--------|
| todo-settings-api | 6/6 | 5/6 | 低（内容质量接近） |
| login-page-ui | 5/5 | 5/5 | 低 |
| platform-mega-scope | 3/3 BLOCKED | 2/3 ONE_SPEC | **高** |

**Mean pass rate:** with_skill 100% · without_skill 83% · delta +17pp

**关键发现：** Scope Check（Phase 1）是 skill 相对基线最不可替代的行为；后端/UI 小需求两者都能写 spec，但 skill 强制流程与 Report 格式更一致。
