# Workflow State - change-password

- 主题：修改密码功能（DemoApp：已登录改密 + 忘记密码）
- 创建时间：2026-05-18 12:00
- 当前阶段：plan-stories
- 当前任务（dev-execution 用）：-

## 原始需求输入（autopilot 维护，下游只读）
- 口述：> 帮我做一个修改密码功能
- PRD：N/A
- Figma：N/A
- API：N/A
- Jira：N/A
- 其他：N/A
- 备注：新建工作流；无补充素材；B 路径多轮澄清完成

## 已知信息要点（autopilot 维护，下游 skill 启动前必读）
- 落点：DemoApp iOS Swift UIKit，与国金 login-page 同体系
- 双流程：F1 已登录改密；F2 忘记密码（send-reset-sms 独立）
- 密码：6–20 位，字母+数字；Mock 旧密码 `OldPass1`，重置码 `123456`
- F1 成功：clearLoginSession + resetToLoginScreen
- 入口：Home「账户安全」；Login「忘记密码」
- 登录成功：push HomeViewController
- Mock 契约：`.autopilot/change-password/inputs/mock-api-change-password.md`

## 产物索引
- requirement.md：✅（2026-05-18）
- tech-spec.md：✅（2026-05-18）
- plan.md：⬜
- tasks/：⬜
- requirement-review.md：⬜

## 阶段决策日志
- [2026-05-18 12:00] cold start 完成，素材：口述（一句话）
- [2026-05-18 12:30] requirement-clarification 完成，产出：.autopilot/change-password/requirement.md
- [2026-05-18 13:00] tech-spec-design 完成，产出：.autopilot/change-password/tech-spec.md、inputs/mock-api-change-password.md
