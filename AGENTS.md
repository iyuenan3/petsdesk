# AGENTS.md · petsdesk

> Codex 入口。本文件与 `CLAUDE.md` 指向同一套真相源，内容不重复。

## 你要做的事
把 Maxwell 家真实的 **7 猫 2 狗** 做成 macOS 桌面宠物。纯陪伴，**不接任何 agent 状态**（这不是 Codex Pets 的克隆，见 `AIREADME/DECISIONS.md` ADR-001）。

## 首读顺序
1. **`HANDOFF-CODEX.md`** ← 从这里开始，里面有分阶段的具体任务和验收标准
2. `AIREADME/CORE.md` ← 身份、Non-Goals、六条红线
3. `AIREADME/SPEC.md` ← 宠物包格式（素材侧与代码侧唯一契约）
4. `AIREADME/ARCHITECTURE.md` ← 结构、关键选型、**7 条禁改项**
5. `AIREADME/DECISIONS.md` ← 每个选型背后的理由与被否决的方案（ADR-011 / 012 修的是立项稿里的事实错误，别跳过）

`CLAUDE.md` 是同一套内容的 router 版本，读了上面这些就不必再读。

## 三条最容易违反的红线
- **不抢焦点**：nonactivating panel，不进 Dock / Cmd-Tab。
- **idle 接近零 CPU**：硬性验收项，不是优化项。用 `NSView.displayLink(target:selector:)`（`CVDisplayLink` 已弃用禁用），禁止 `Timer` 循环、禁止定时轮询鼠标位置。
- **代码里不出现任何一只宠物的名字或专属逻辑**：一切从 `pets/` 读。

## 改了架构或格式怎么办
回写 `AIREADME/`：架构 / 选型 → `ARCHITECTURE` + 追加一条 `DECISIONS` ADR；包格式 → `SPEC`。
AIREADME 是本项目与 Claude Code 侧共同的真相源，脱节了两边都会做错。
