# CLAUDE.md · petsdesk（桌上九只）· router

> macOS 桌面宠物：把 Maxwell 家真实的 **7 猫 2 狗** 养在桌面上。纯陪伴，**不接任何 agent 状态**。
> 本文件是 router；详细真相源在 `AIREADME/`（先读 `AIREADME/INDEX.md`）。
> 实现交给 **Codex**（其 gpt-image-2 是素材管线唯一图源），Codex 的入口是 `AGENTS.md`，内容指向同一套 AIREADME。

## 状态
立项 2026-07-27（周一）。**pre-code，零代码零素材。**
当前唯一在跑的事 = **v0 画风试片**：1 只 × 3 风格（像素 / 粗描边 Q 版 / 拟真毛绒），按 **120pt 真实尺寸**摆在壁纸上评审。画风未定之前不铺量产素材。
渲染器骨架可与试片并行（用占位素材验证穿透 / 不抢焦点 / idle 功耗）。
阻塞项：**Maxwell 尚未交付 9 只的参考照片**，也未指定试片对象。

立项当天跑过一轮多 agent 对抗验证（4 视角 8 条指控确认 4 条），修掉两个事实错误：
① 跨进程穿透归因错（是 WindowServer 按窗口 alpha 判，不是 `hitTest` 返回 `nil`）→ ADR-002 订正 + 禁改项 6；
② `gpt-image-2` 不支持透明背景，v0 试片改走 `gpt-image-1.5` → ADR-012。
另修渲染循环选型（`CVDisplayLink` 已弃用 → ADR-011）与产出落点（三视图 / prompt 规格原本都落在 gitignore 目录里）。

## 加载路由（任务 → 读）
| 任务 | 读 |
|---|---|
| 了解定位 / 红线 | `AIREADME/CORE` |
| 接手实现 | `HANDOFF-CODEX.md` → `AIREADME/CORE` → `SPEC` → `ARCHITECTURE` |
| 改架构 / 选型 | `AIREADME/ARCHITECTURE` + `DECISIONS` |
| 加功能 / 产品 | `AIREADME/PRD` + `ROADMAP` + `CONVENTIONS` |
| 出素材 / 生图 | `AIREADME/SPEC`（包格式）+ `CONVENTIONS`（素材约定）+ ADR-005/006/007 |
| 依赖关系 | `AIREADME/RELATIONS` |
| 部署 | `AIREADME/DEPLOYMENT`（N/A，纯本地 app）|

## 红线（详见 `AIREADME/CORE`「绝不」）
- **绝不抢焦点**：nonactivating panel，不进 Dock / Cmd-Tab，点它不切 app。
- **绝不干扰工作**：默认背景生物，鼠标划过不响应；全屏 / 共享 / 锁屏自动隐藏并**停止渲染**；逗猫棒必须显式进出模式。
- **绝不高功耗常驻**：idle 接近零 CPU。这是硬性验收项，不是优化项。
- **绝不联网**：app 无任何出站连接。素材生成是构建期离线行为。
- **绝不把 `assets/reference/` 的原始照片提交进 git。**
- **绝不为帧数牺牲一致性**：宁可少状态少帧靠程序化补，也不能有一只在某些帧上不像它本猫。
- **绝不在代码里硬编码任何一只宠物**（名字 / 花色 / 专属逻辑），一切从 `pets/` 读。

## 维护责任（什么变 → 更新哪个 AIREADME）
- 架构 / 选型变 → `ARCHITECTURE`（+ `DECISIONS` 记理由）
- 宠物包格式变 → `SPEC`（**素材侧和渲染器侧都依赖它，改了必须同步**）
- 产品方向 / 交互变 → `PRD` + `ROADMAP`
- 素材 / 命名约定变 → `CONVENTIONS`
- 里程碑 → `CHANGELOG`（每次 release 附 `powermetrics` idle 功耗实测数字）
- 踩坑 / 事故 → `MEMORY`

## 目录
```
AIREADME/                    真相源（先读 INDEX）
HANDOFF-CODEX.md             交给 Codex 的交接作业书
AGENTS.md                    Codex 入口（指向 CLAUDE.md + AIREADME）
assets/reference/            原始参考照片 · gitignore · 绝不提交
assets/trials/               试片暂存 · gitignore · 不留档
assets/prompts/<style>.md    风格 prompt 规格 · 入 git · 比任何一张图都值钱
pets/<pet-id>/canonical/     三视图，一致性链的真相源 · 入 git
pets/<pet-id>/               宠物包（帧图 + layers + pet.json）· 入 git
pets/relations.json          9×9 关系矩阵
src/                         Swift 源码（尚未开始）
```

## 元信息
- git: main，**本地私有仓，不 push**（宠物照片与家庭信息，且无对外分发计划）。
- slug `petsdesk` / 中文名「桌上九只」。命名规范见全局 CLAUDE.md（slug 全小写连字符）。
- 中文产出**不使用破折号**（`——` / `—`），见 `AIREADME/CONVENTIONS`。
- AIREADME 体系：`/aireadme` 触发维护；标准在 `~/.claude/skills/aireadme/`。
