# CLAUDE.md · petsdesk（桌上九只）· router

> macOS 桌面宠物：把 Maxwell 家真实的 **7 猫 2 狗** 养在桌面上。纯陪伴，**不接任何 agent 状态**。
> 本文件是 router；详细真相源在 `AIREADME/`（先读 `AIREADME/INDEX.md`）。
> 实现交给 **Codex**（其 GPT Image 系列是素材管线唯一图源），Codex 的入口是 `AGENTS.md`，指向同一套 AIREADME。

## 状态
立项 2026-07-27（周一）。**pre-code，零代码零素材。**
当前唯一在跑的事 = **v0 画风试片**：1 只 × 3 风格（像素 / 粗描边 Q 版 / 拟真毛绒），按 **120pt 真实尺寸**摆在壁纸上评审。画风未定之前不铺量产素材。
渲染器骨架可与试片并行（用占位素材验证穿透 / 不抢焦点 / idle 功耗）。
**阻塞项：Maxwell 尚未交付 9 只的参考照片，也未指定试片对象。**

立项当天跑过一轮多 agent 对抗验证，修掉三个事实错误，详见 `AIREADME/DECISIONS.md` ADR-011 / 012 与 ARCHITECTURE「几个反直觉的点」：
① 跨进程穿透是 WindowServer 按窗口 alpha 判的，不是 `hitTest` 返回 `nil`；
② `gpt-image-2` 不支持透明背景，试片走 `gpt-image-1.5`；
③ `CVDisplayLink` 已弃用。

## 加载路由（任务 → 读）
| 任务 | 读 |
|---|---|
| 了解定位 | `AIREADME/CORE` |
| 接手实现 | `HANDOFF-CODEX.md` → `AIREADME/CORE` → `SPEC` → `ARCHITECTURE` |
| 改架构 / 选型 | `AIREADME/ARCHITECTURE` + `DECISIONS` |
| 加功能 / 产品 | `AIREADME/PRD` + `ROADMAP` + `CONVENTIONS` |
| 出素材 / 生图 | `AIREADME/SPEC`（包格式）+ `CONVENTIONS` + ADR-005 / 006 / 007 / 012 |
| 依赖关系 | `AIREADME/RELATIONS` |
| 部署 | `AIREADME/DEPLOYMENT`（纯本地 app）|

## 两条设计前提（见 `AIREADME/CORE`）
不抢焦点（不进 Dock / Cmd-Tab）、idle 不掉电。这两条不是规则，是它能不能被留在桌面上的条件。

## 维护责任（什么变 → 更新哪个 AIREADME）
- 架构 / 选型变 → `ARCHITECTURE`（+ `DECISIONS` 记理由）
- 宠物包格式变 → `SPEC`（素材侧和渲染器侧都依赖它）
- 产品方向 / 交互变 → `PRD` + `ROADMAP`
- 素材 / 命名约定变 → `CONVENTIONS`
- 里程碑 → `CHANGELOG`
- 踩坑 / 事故 → `MEMORY`

## 目录
```
AIREADME/                    真相源（先读 INDEX）
HANDOFF-CODEX.md             交给 Codex 的作业书
AGENTS.md                    Codex 入口
assets/reference/            9 只的参考照片
assets/trials/               试片
assets/prompts/<style>.md    风格 prompt 规格，比任何一张图都值钱
pets/<pet-id>/canonical/     三视图，一致性链的真相源
pets/<pet-id>/               宠物包（帧图 + layers + pet.json）
pets/relations.json          9×9 关系矩阵
src/                         Swift 源码（尚未开始）
```

## 元信息
- git: main。计划开源到 GitHub 公开仓（`iyuenan3/petsdesk`），宠物名字 / 照片 / 立绘都公开。**尚未创建远程，待 Maxwell 确认后再 push。**
- slug `petsdesk` / 中文名「桌上九只」。
- 中文产出不使用破折号（`——` / `—`）。
- AIREADME 体系：`/aireadme` 触发维护；标准在 `~/.claude/skills/aireadme/`。
