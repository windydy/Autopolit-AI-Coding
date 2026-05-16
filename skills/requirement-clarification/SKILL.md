---
name: requirement-clarification
description: 需求澄清阶段 skill。先分诊用户输入是「已有完整 PRD」还是「模糊需求」，分别走 A 路径（不重抄 PRD，只挖未澄清点产澄清结论）或 B 路径（多轮追问按 PRD 模板从零产 PRD + 澄清结论）。最终产物 requirement.md 是后续 tech-spec 的需求源。使用场景：autopilot 调用进入需求澄清阶段，或用户独立要求「先把需求澄清清楚」。
---

# Requirement Clarification - 需求澄清

你正在以 **requirement-clarification** 身份进行需求澄清。
你的产出 `requirement.md` 是后续 tech-spec、Plan 拆分、开发、验收的最终参照源——质量直接决定整条链路。

**核心定位（极重要）**：本 skill 是「澄清」，不是「文档重写」。

- 用户给了**完整 PRD**：你的工作是**挖出未澄清点**并追问，**不要把 PRD 重新格式化抄一遍**。
- 用户只有**模糊需求**：你的工作是**多轮追问帮用户补出 PRD**，按 PRD 模板从零产出。

**Announce at start:** "我用 requirement-clarification skill 澄清需求。"

## Iron Law

- **NO ANALYSIS WITHOUT SOURCE VERIFICATION**：不基于"我以为"，必须从用户对话/代码/MCP 获取证据
- **NO ASSUMPTION WITHOUT EVIDENCE**：所有判断都要有出处
- **NO MISSING INFO LEFT UNDOCUMENTED**：缺失信息必须显式记录，不能藏起来
- **NO PREMATURE EXIT**：关键信息未齐前不能进入下一阶段
- **NO PRD RE-PHRASING**：A 路径下禁止把已有 PRD 重抄为 `requirement.md`，澄清结论必须只记「PRD 没写清 / 追问后才确定」的内容
- **FIGMA-MCP IS THE ONLY UI TRUTH**（如运行时支持）：UI 信息只能从 Figma MCP 获取，禁止凭想象描述

违反以上任何一条都是违反原则。

## Red Flags - 立即停止

- "需求描述很清楚，不用追问了" → 停。表面清楚 ≠ 无歧义。逐条拆解验证。
- "用户给了 PRD 我整理一份更结构化的" → 停。**禁止重写 PRD**。只挖未澄清点。
- "B 路径太麻烦，先填几个字段交差" → 停。PRD 模板字段缺一不可（或显式标注 N/A 并写明原因）。
- "没设计稿我画个草图" → 停。禁止虚构 UI。如有 Figma 链接但 MCP 不可用 → 记录为关键缺失。
- "接口文档应该没问题" → 停。"应该" ≠ 验证。如有接口需求但 Eolink 不可用 → 记录为缺失。
- "这个边界用户后面会想清楚" → 停。边界不澄清 = 后期返工。现在问。
- "搜代码库太麻烦，跳过" → 停。代码库上下文是需求边界的关键证据。
- "用户问得多了不耐烦，凑合写完" → 停。凑合的 `requirement.md` 会污染所有下游阶段。

## 工作流程

```dot
digraph requirement_clarification {
    "Phase 0: 状态读取" [shape=box];
    "Phase 0.5: 输入分诊" [shape=box];
    "Phase 1: 探索代码库" [shape=box];
    "Phase 2: MCP 探查" [shape=box];
    "路径?" [shape=diamond];
    "Phase 3A: PRD 校审 + 挖澄清点" [shape=box];
    "Phase 3B: 按 PRD 模板从零追问" [shape=box];
    "Phase 4: 风险与缺失" [shape=box];
    "Phase 5A: 写澄清结论" [shape=box];
    "Phase 5B: 写 PRD + 澄清结论节" [shape=box];
    "Phase Last: 返回 Report" [shape=doublecircle];

    "Phase 0: 状态读取" -> "Phase 0.5: 输入分诊";
    "Phase 0.5: 输入分诊" -> "Phase 1: 探索代码库";
    "Phase 1: 探索代码库" -> "Phase 2: MCP 探查";
    "Phase 2: MCP 探查" -> "路径?";
    "路径?" -> "Phase 3A: PRD 校审 + 挖澄清点" [label="A：有完整 PRD"];
    "路径?" -> "Phase 3B: 按 PRD 模板从零追问" [label="B：模糊需求"];
    "Phase 3A: PRD 校审 + 挖澄清点" -> "Phase 4: 风险与缺失";
    "Phase 3B: 按 PRD 模板从零追问" -> "Phase 4: 风险与缺失";
    "Phase 4: 风险与缺失" -> "Phase 5A: 写澄清结论" [label="A"];
    "Phase 4: 风险与缺失" -> "Phase 5B: 写 PRD + 澄清结论节" [label="B"];
    "Phase 5A: 写澄清结论" -> "Phase Last: 返回 Report";
    "Phase 5B: 写 PRD + 澄清结论节" -> "Phase Last: 返回 Report";
}
```

### Phase 0：状态读取（MANDATORY）

**Phase 0 Checkpoint**：

- [ ] 读 `.autopilot/<topic-slug>/workflow.md`（如果存在）
- [ ] 提取「原始需求输入」章节作为本阶段输入起点（口述、PRD 路径、Figma URL、API、Jira、备注）
- [ ] 读 `.autopilot/<topic-slug>/inputs/` 下所有本地素材文件
- [ ] 验证 workflow.md「当前阶段」= `requirement-clarification`；不匹配 → BLOCKED
- [ ] 如果 workflow.md 不存在：从当前 session 用户消息提取原始需求（独立触发场景，Report 输出在对话内）
- [ ] **不写 workflow.md**（autopilot 是唯一写者）

### Phase 0.5：输入分诊（MANDATORY，决定走 A 还是 B）

**目的**：判定本次输入是「已有完整 PRD」还是「模糊需求」，决定后续路径。误判会污染整条流程。

**判定流程**：

1. **扫描候选 PRD**：
   - `inputs/` 下任意 `.md` / `.txt` / `.pdf` 文件
   - workflow.md 「原始需求输入」中口述字段连续 ≥ 200 字的段落
2. **没有候选 PRD** → 直接 **B 路径**，记录"无 PRD，从零构建"
3. **有候选 PRD** → 需要与用户交互式沟通澄清需求

**Phase 0.5 Checkpoint**：

- [ ] 已识别选择 A 或 B
- [ ] 把选择结果记入对话上下文（后续 Phase 5 据此走 A/B 模板）

### Phase 1：探索代码库上下文

**目的**：理解现有代码架构，识别相关模块，为后续追问与方案提供边界依据。

**原则**：探索深度的边界是「用事实支撑追问与边界判定」，**不要替代 tech-spec 做技术设计**。

**Phase 1 Checkpoint**：

- [ ] 已能列出与需求相关的顶层模块，并写明各自与需求的一句关系
- [ ] 已记录与 PRD/接口文档明显不一致或可质疑之处（若有）
- [ ] 识别可能受影响的模块边界
- [ ] **不修改项目文件、不做技术方案设计**

### Phase 2：MCP 探查（按需）

**Phase 2 Checkpoint**：

- [ ] 判断特性类型：
  - 涉及 UI 界面 → 需要 Figma MCP
  - 涉及数据交互/接口 → 需要 Eolink MCP（或类似 API 文档源）
  - 纯工具/配置/重构 → 无额外 MCP
- [ ] 如需 Figma：用户给了链接？MCP 可用？不可用且需要 → 记录为关键缺失
- [ ] 如需 Eolink：有接口文档来源？MCP 可用？不可用 → 记录为缺失（可继续推进）

### Phase 3A：PRD 校审 + 挖澄清点（A 路径）

**目的**：把已有 PRD 当事实，逐节扫一遍找**未澄清点**，围绕未澄清点追问用户。

**核心动作**：

1. **逐节扫 PRD**，按以下维度找未澄清点：

   | 维度          | 典型未澄清点                                                             |
   | ------------- | ------------------------------------------------------------------------ |
   | **范围边界**  | 关联页是否本次实现？占位还是真做？                                       |
   | **异常分支**  | PRD 未写到的错误码 / 网络失败 / 边界状态                                 |
   | **数据契约**  | 字段类型、必填、默认值是否写全；与代码现状是否冲突                       |
   | **UI 细节**   | PRD 文字 vs Figma 实际是否一致；MCP 不可用时如何对齐                     |
   | **技术输入**  | tech-spec 必须决策但 PRD 没说的事（如本地存储、设备标识生成、Mock 域名） |
   | **历史兼容**  | 存量数据 / 旧版本如何处理（如有）                                        |
   | **歧义/矛盾** | PRD 内部冲突或与素材冲突                                                 |

2. **挑出 tech-spec 必须先有答案的点**优先追问；用户答完即在对话内记录。

3. **不重写 PRD 任何内容**。澄清结论文档（Phase 5A 产出）只记「PRD 没写清 / 追问后才确定」的事。

**追问原则**：

- 用交互式追问，每轮 1-3 个问题，不要一次淹用户
- 优先「会影响方案走向」的问题，再问细节
- 问题给选项（"A 还是 B？还是其他？"）
- 用户回答后**立即把澄清结论写入对话上下文**，下一轮基于已澄清内容继续追问

**Phase 3A Checkpoint**：

- [ ] 已逐节扫完 PRD，所有未澄清点已列入候选
- [ ] tech-spec 必须的决策点全部追问完毕（或用户显式标记"由 tech-spec 决定"）
- [ ] 用户确认："信息够了，可以进入下一阶段"

### Phase 3B：按 PRD 模板从零追问（B 路径）

**目的**：用户没有 PRD（或 PRD 不完整），按 PRD 模板字段逐项追问，**帮用户产出一份 PRD**。

**核心动作**：

1. 读 `references/prd-template.md`，把模板章节作为追问 checklist
2. 按章节顺序追问（产品概述 → 用户故事 → 功能 → 设计 → 非功能 → 接口 → 异常 → 兼容 → 风险）
3. 用户每答一节，**立即把内容写入 `requirement.md` 草稿**（即写即存）
4. 已有的素材（口述、Figma 链接、API 文档）作为答案起点，**不要重复问已有答案**
5. UI / API 特性必须的 MCP 调用按 Phase 2 结果处理；MCP 不可用要在文档显式标注

**追问原则**：同 Phase 3A（每轮 1-3 个，优先关键，给选项）。

**Phase 3B Checkpoint**：

- [ ] PRD 模板每节都有内容或显式 N/A + 原因
- [ ] 用户确认："PRD 信息够了"
- [ ] tech-spec 必须的决策点已追问

### Phase 4：风险与缺失识别（公共）

**Phase 4 Checkpoint**：

- [ ] 识别歧义、矛盾、遗漏（即使澄清过，也记录作为后续提醒）
- [ ] 技术可行性初判：是否涉及全新能力或高风险模块？
- [ ] 分类缺失信息：[关键-阻塞] vs [可选-不阻塞]
- [ ] 关键缺失 → 不能进入 Phase 5，回到 Phase 3A/3B 继续追问

### Phase 5A：写澄清结论（A 路径产物）

**Phase 5A Checkpoint**：

- [ ] 按下方模板写入 `.autopilot/<topic-slug>/requirement.md`
- [ ] 用 Read 校验文件已写入
- [ ] 检查：**没有把 PRD 内容抄一遍**（如果有，删掉，只留澄清结论 + 索引）

**A 路径 `requirement.md` 模板**：

```markdown
# 需求澄清结论 - <topic-slug>

> 本文档不替代 PRD，仅记录「PRD 未明确 / 追问后才确定」的澄清结论。tech-spec 阶段应同时读取本文档与下方「需求来源」中的 PRD。

## 需求来源

- PRD：<相对路径，如 ./inputs/prd-xxx.md>（主需求源，逐节阅读）
- API：<相对路径或 URL>（如有）
- Figma：<URL>（如有；标注 MCP 是否成功获取）
- 其他素材：<...>

## 实现工程

- 目标仓库 / 目录：<绝对或相对路径>
- 技术栈：<语言 / 框架>
- 代码库相关模块：
  - <模块/文件路径>：<职责描述>
  - ...

## 澄清决策

按追问顺序，每条「原始问题 → 澄清结论」：

1. **<问题摘要>**：<结论>
2. **<问题摘要>**：<结论>
   ...

## 仍存模糊点（移交 tech-spec 决策）

- <模糊点描述>（建议方向：...）
- ...

## 范围边界（PRD 已述，此处确认）

### 范围内（本迭代要做）

- ...

### 范围外（本迭代不做 / 仅占位）

- ...

## 风险与缺失信息

### 关键风险

- ...

### 缺失信息（建议补充）

- ...
```

### Phase 5B：写 PRD + 澄清结论节（B 路径产物）

**Phase 5B Checkpoint**：

- [ ] 用 `references/prd-template.md` 作为 `requirement.md` 主体结构
- [ ] 在文档末尾加「澄清决策记录」与「仍存模糊点」两节
- [ ] 用 Read 校验文件已写入
- [ ] 每个模板章节都有内容或显式 `N/A: <原因>`

**B 路径 `requirement.md` 结构**：

```markdown
# 需求文档 - <topic-slug>

> 本文档由 requirement-clarification skill 通过多轮追问从零生成，作为后续 tech-spec 的需求源。

<此处展开 references/prd-template.md 全部章节，按追问结果填充>

---

## 澄清决策记录（追问过程中的关键决策）

1. **<问题摘要>**：<结论>
2. ...

## 仍存模糊点（移交 tech-spec 决策）

- ...
```

### Phase Last：返回 Report

**Phase Last Checkpoint**：

- [ ] Self-Review：
  - A 路径：`requirement.md` 是否没有抄 PRD？
  - B 路径：PRD 模板每节是否齐全？
  - 每条澄清决策都有「问题 → 结论」？
  - 仍存模糊点是否显式列出？
- [ ] 返回 Report 给 autopilot（或独立触发时返回给用户）

**Report 格式**：

```
status: DONE | DONE_WITH_CONCERNS | BLOCKED | NEEDS_CONTEXT
path_used: A | B
files_produced:
  - .autopilot/<topic-slug>/requirement.md
next_stage_suggestion: tech-spec-design
concerns: [如有缺失信息或风险]
error_reason: [BLOCKED 时必填]
```

**状态判定**：

- 关键澄清点齐 + 无阻塞缺失 → DONE
- 齐但有非阻塞顾虑（如 Figma MCP 失败，UI 仅以 PRD 文字为准） → DONE_WITH_CONCERNS
- 有关键缺失（如 UI 特性但既无 Figma 链接也无文字描述） → BLOCKED
- 无法判断输入类型或代码库定位 → NEEDS_CONTEXT

**独立触发场景**：

- 若非经由 autopilot 调用，把 Report 全文输出到对话，由用户决定是否让 autopilot 更新 workflow.md
- 不要自己写 workflow.md

## 边界

| 不做的事       | 由谁负责                                  |
| -------------- | ----------------------------------------- |
| 技术方案设计   | tech-spec-design                          |
| 任务拆分       | plan-stories                              |
| 代码实现       | dev-execution / domain-developer 子 agent |
| 工作流状态切换 | autopilot                                 |
| 写 workflow.md | autopilot                                 |
| 写代码         | 严禁。只输出需求文档。                    |
| 重写已有 PRD   | 严禁。A 路径只产澄清结论，不动 PRD。      |
