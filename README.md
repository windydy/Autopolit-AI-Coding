# Autopilot AI 研发工作流

将 `GOAL.md` 描述的 AI 研发工作流落地为一套可复用的 skill 与子 agent，跨运行时可用（Cursor / Claude Code / 独立 runtime）。

## 快速开始

### 启动 autopilot（cold start）

在支持 SKILL 加载的运行时（Cursor / Claude Code），对 agent 说：

> 用 autopilot 帮我做 <需求描述>

autopilot 会主动询问你提供哪些素材（任意组合，至少一项）：
- 口述描述
- PRD 文档（本地文件路径）
- Figma 链接
- API 文档（本地文件或链接）
- Jira / 其他外部链接

收集完毕后，autopilot 会创建 `.autopilot/<topic-slug>/` 工作目录并依次串联 5 个阶段：

1. **requirement-clarification**：多轮澄清需求 → `requirement.md`
2. **tech-spec-design**：技术方案 → `tech-spec.md`
3. **plan-stories**：任务拆分 → `plan.md`
4. **dev-execution**：按任务串行执行 dev → spec-check → quality-check → `tasks/*/implementation.md`、`spec-check.md`、`quality-check.md`
5. **requirement-review**：需求级最终验收 → `requirement-review.md`

每个阶段切换都有人门禁，等你 confirm 才进入下一阶段。

### 恢复中断的工作流（resume）

> 继续 <topic-slug>

autopilot 会读 `.autopilot/<topic-slug>/workflow.md` 找到中断点继续。

### 独立调用某阶段 skill

你也可以跳过 autopilot 直接调用某阶段 skill（如"基于方案拆任务"会触发 plan-stories）。阶段 skill 完成后会输出 Report 让你决定是否更新 workflow.md。

## 目录结构

```
项目根/
├── README.md                     # 本文件
├── GOAL.md                       # 项目目标
├── docs/superpowers/
│   ├── specs/                    # 设计文档
│   └── plans/                    # 实施计划
│
├── agents.legacy/                # 旧 agent 归档（审计用）
│
├── skills/
│   ├── autopilot/SKILL.md                 # 总入口
│   ├── requirement-clarification/SKILL.md # 阶段 1
│   ├── tech-spec-design/SKILL.md          # 阶段 2
│   ├── plan-stories/SKILL.md              # 阶段 3
│   ├── dev-execution/
│   │   ├── SKILL.md                       # 阶段 4
│   │   ├── domain-developer-prompt.md     # 子 agent
│   │   ├── spec-checker-prompt.md         # 子 agent
│   │   └── quality-reviewer-prompt.md     # 子 agent
│   └── requirement-review/
│       ├── SKILL.md                       # 阶段 5
│       └── requirement-checker-prompt.md  # 子 agent
│
└── .autopilot/<topic-slug>/      # 运行时产物（每个需求一个目录）
    ├── workflow.md               # 工作流状态
    ├── inputs/                   # 原始素材（PRD 等）副本
    ├── requirement.md
    ├── tech-spec.md
    ├── plan.md
    ├── tasks/01-<slug>/{implementation,spec-check,quality-check}.md
    └── requirement-review.md
```

## 设计原则

1. **阶段 skill vs 子 agent**：阶段 skill 在当前 session 内由父 agent Read + follow（支持多轮交互）；子 agent 由父 skill 派生为独立 subagent（隔离上下文，单一职责）
2. **工具中性**：依赖 Read / Write / Edit / Bash / Glob / Grep + 派生子 agent，跨运行时通用
3. **集中责任**：autopilot 是 `workflow.md` 的唯一持续写者；阶段 skill 只读
4. **Iron Law 自包含**：每个 SKILL.md 与子 agent prompt 各自包含约束，不依赖全局文件
5. **人门禁**：阶段切换必须人 confirm
6. **状态文件人类可读**：`workflow.md` 是 markdown，人可肉眼审计

## 参考

- 项目目标：[`GOAL.md`](./GOAL.md)
- 设计文档：[`docs/superpowers/specs/2026-05-14-autopilot-skill-workflow-design.md`](./docs/superpowers/specs/2026-05-14-autopilot-skill-workflow-design.md)
- 实施计划：[`docs/superpowers/plans/2026-05-14-autopilot-workflow-implementation.md`](./docs/superpowers/plans/2026-05-14-autopilot-workflow-implementation.md)
- 旧 agent 迁移：[`agents.legacy/README.md`](./agents.legacy/README.md)
