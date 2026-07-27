# AGENTS.md · petsdesk

Codex 入口。真相源在 `AIREADME/`，本文件不重复内容。

## 你要做的事
把 Maxwell 家真实的 **7 猫 2 狗** 做成 macOS 桌面宠物。纯陪伴，**不接任何 agent 状态**（这不是 Codex Pets 的克隆，见 `AIREADME/DECISIONS.md` ADR-001）。

## 首读顺序
1. **`HANDOFF-CODEX.md`** ← 从这里开始，分阶段任务和验收标准都在里面
2. `AIREADME/CORE.md` ← 身份、Non-Goals、两条设计前提
3. `AIREADME/SPEC.md` ← 宠物包格式（素材侧与代码侧的对齐点）
4. `AIREADME/ARCHITECTURE.md` ← 结构、选型、**几个反直觉的点**（那节能省你很多时间）
5. `AIREADME/DECISIONS.md` ← 每个选型的理由和被否决的方案。ADR-011 / 012 是立项后查出来的事实错误，别跳过

`CLAUDE.md` 是同一套内容的 router 版本，读了上面这些就不必再读。

## 改了架构或格式
回写 `AIREADME/`：架构 / 选型 → `ARCHITECTURE` + 追加一条 `DECISIONS` ADR；包格式 → `SPEC`。
AIREADME 是本项目与 Claude Code 侧共同的真相源，脱节了两边都会做错。
