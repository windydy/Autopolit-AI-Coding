# Workflow State - login-page

- 主题：国金证券财富服务登录页（快捷登录 + 手机号登录）
- 创建时间：2026-05-15 14:00
- 当前阶段：done
- 当前任务（dev-execution 用）：-

## 原始需求输入（autopilot 维护，下游只读）
- 口述：N/A
- PRD：./inputs/prd-requirements.md
- Figma：https://www.figma.com/design/bCDRpYY1y1YX147DnSG8Lq/Untitled?node-id=368-714
- API：./inputs/mock-api-login.md
- Jira：N/A
- 其他：N/A
- 备注：PRD 中提及的关联页面（手机号登录/注册页、协议详情页、首页）是否在本需求范围内待确认

## 已知信息要点（autopilot 维护，下游 skill 启动前必读）
- 登录页提供两种入口：快捷登录（设备指纹）和手机号验证码登录
- 两种登录方式都需要先勾选同意协议（用户协议 + 隐私协议）
- 登录后 token 有效期 7 天，过期前 24h 自动刷新
- 涉及 6 个 API 接口（quick-login、sms-login、send-sms、refresh-token、logout、agreements）
- 设计规范：iPhone 750px 基准，品牌色 #F93838，链接色 #2B73FF
- 兼容 iOS 14+ / Android 8+，适配刘海屏

## 产物索引
- requirement.md：⬜
- tech-spec.md：⬜
- plan.md：⬜
- tasks/：⬜
- requirement-review.md：⬜

## 阶段决策日志
- [2026-05-15 14:00] cold start 完成，素材：PRD（prd-requirements.md）、API 文档（mock-api-login.md）、Figma 链接
