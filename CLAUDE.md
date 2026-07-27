# CLAUDE.md · petsdesk（桌面宠物）· router

> macOS 桌面宠物：把 Maxwell 家真实的 **7 猫 2 狗** 养在桌面上。纯陪伴，**不接任何 agent 状态**。
> 本文件是 router；详细真相源在 `AIREADME/`（先读 `AIREADME/INDEX.md`）。
> 实现交给 **Codex**（其 GPT Image 系列是素材管线唯一图源），Codex 的入口是 `AGENTS.md`，指向同一套 AIREADME。

## 状态
立项 2026-07-27。当前处于 **Swift/AppKit 技术原型阶段**，正式宠物素材尚未开始制作。

已完成九宠占位共享世界、每显示器被动舞台、每宠物交互窗口、自由与专注状态机、拖拽、抚摸、逐只收纳与放出、四类道具、家庭包解析校验和 39 项测试。

当前两个待用户参与的闸口：

1. Mac 解锁并完成一次 ChatGPT Computer Use 系统授权后，补真实鼠标和跨 app 输入验收。
2. Maxwell 提供九只的参考照片并指定试片对象后，再进入画风评审。画风未定之前不批量生成素材。

重要事实见 `AIREADME/DECISIONS.md` ADR-011 / 012 / 021 / 022：
① 共享世界与一宠一交互窗口不冲突，整屏鼠标门控已被目标机证伪；
② `gpt-image-2` 不支持透明背景，试片走 `gpt-image-1.5`；
③ `CVDisplayLink` 已弃用；
④ 全屏视频保护暂不进入当前 MVP。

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
src/                         Swift 源码
Tests/                       39 项核心测试
tools/                       目标机输入与窗口诊断工具
```

## 元信息
- git: `codex/overnight-foundation`。GitHub 公开仓为 `iyuenan3/petsdesk`，宠物名字 / 照片 / 立绘都可以公开。
- slug `petsdesk` / 中文名「桌面宠物」。
- 中文产出不使用 U+2014 破折号。
- AIREADME 体系：`/aireadme` 触发维护；标准在 `~/.claude/skills/aireadme/`。
