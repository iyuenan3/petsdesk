# MEMORY · petsdesk（append-only）

> 每条 = 现象 + 根因 + 结论 / 避免。踩坑与事故记这里，决策记 DECISIONS。

⚑ 立项占位，尚无实战记录。

预期最先踩到的几个坑（**未验证，属预判不属记录**，真踩到后按格式改写成正式条目）：
- 生图模型派生帧时花色位置漂移（预判缓解见 ADR-007）
- 全屏透明 panel 在多显示器 / 外接屏热插拔时坐标系错乱
- `hitTest` 用 alpha 掩码时，Retina 缩放导致命中判定与视觉偏移
- 可见性检测选型：`NSWorkspace` 其实**没有**全屏应用 / 屏幕共享 / 锁屏的通知（只有 `activeSpaceDidChange`）。预定方案 = `NSWindow.occlusionState` + displayLink 自动挂起 + `com.apple.screenIsLocked`（走 `DistributedNotificationCenter`），别再往 `NSWorkspace` 上找
- **外部风险**：macOS 26 系列上「透明区域点击穿透」与「borderless 窗口可点性」这两条 OS 行为已回归过不止一次（社区报告：26.3 RC 破坏 → 26.3 正式修复 → 26.4 beta 复发；同批报告里去掉 `.titled` 的窗口不可点，正命中本项目的 `.borderless` 配置）。开发机当前 26.5.2。
  **结论：M3 一旦失败，先验 OS 行为（最小复现一个空的透明 panel / 换一版系统）再查自己的代码。** 这条属外部风险，不进 ARCHITECTURE 正文。
