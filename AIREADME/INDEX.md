# petsdesk · 桌上九只 · AIREADME
> macOS 桌面宠物：把 Maxwell 家真实的 7 猫 2 狗养在桌面上，纯陪伴、不接任何 agent 状态 ｜ 生命周期: 立项 pre-code
> last-synced: 753081b · 2026-07-27
<!-- 立项首个 commit；check.sh --drift 据此算 AIREADME 落后 HEAD 多少 commit -->

## 状态
| 文件 | 状态 | 摘要 |
|---|:--:|---|
| CORE | ✅ | 身份（纯陪伴桌宠）/ Non-Goals（不接 agent 状态·不养成·不跨平台·不联网）/ 红线（不抢焦点·不干扰·不耗电·不联网·照片不进 git·不为帧数牺牲一致性）|
| RELATIONS | ✅ | 运行时零依赖零网络；素材靠 Codex + gpt-image-2（构建期）；petslog 只作一次性种子数据 |
| ARCHITECTURE | ✅ | 部署目标 macOS 14+ / 验收 26；单个全屏 nonactivating panel + **窗口 alpha 决定穿透 · hitTest 只判命中谁** + displayLink 渲染循环 + PetActor 状态机与图层 + Director 出勤与互动 + 功耗硬约束 + 7 条禁改 |
| PRD | ✅ | win = 缩到 120pt 认得出是哪只且连生 5 张不漂；背景生物 / 性格与关系表 / 出勤 / 稀有事件；交互清单 5 项 |
| DECISIONS | ✅ | ADR-001..012。001-010 立项讨论；**011（displayLink 替 CVDisplayLink）/ 012（gpt-image-2 不支持透明背景，试片走 1.5）来自对抗验证**，修的是立项稿的事实错误 |
| SPEC | ⚑ | 宠物包格式 v0 **draft**：`pet.json` + `relations.json` + 目录（含 `canonical/`）+ 图像规范（真 alpha + alpha 来源 + 抠图验收）。**未经实现验证**，v1 跑通第一只后定稿 |
| ROADMAP | ✅ | Now = v0 画风试片（+ 渲染器骨架并行）/ Next = v1 一只跑通 / Later = v2 九只 · v3 生态 · v4 加分 |
| CONVENTIONS | ⚑ | 素材与命名约定已定；Swift 代码约定待落码后补 |
| MEMORY | ⚑ | 空。含 4 条**预判**坑（未验证），真踩到后改写成正式条目 |
| CHANGELOG | ✅ | v0.0.0 立项 |
| DEPLOYMENT | — | N/A 纯本地 app，无服务端 / 域名 / 网络。唯一长期指标 = idle 功耗 |

## 按任务读
- 跨项目了解 → CORE + RELATIONS
- **接手实现（Codex 首读）** → `../HANDOFF-CODEX.md` → CORE → SPEC → ARCHITECTURE
- 改架构 / 选型 → ARCHITECTURE + DECISIONS
- 加功能 / 产品 → PRD + ROADMAP + CONVENTIONS
- 出素材 → SPEC + CONVENTIONS + ADR-005 / 006 / 007
- 部署 / 运维 → DEPLOYMENT（N/A）
