# MEMORY · petsdesk（append-only）

> 每条 = 现象 + 根因 + 结论 / 避免。踩坑与事故记这里，决策记 DECISIONS。

⚑ 立项占位，尚无实战记录。

预期最先踩到的几个坑（**未验证，属预判不属记录**，真踩到后按格式改写成正式条目）：
- gpt-image2 派生帧时花色位置漂移（预判缓解见 ADR-007）
- 全屏透明 panel 在多显示器 / 外接屏热插拔时坐标系错乱
- `hitTest` 用 alpha 掩码时，Retina 缩放导致命中判定与视觉偏移
- 全屏应用检测（`NSWorkspace` 通知 vs 轮询）在 Space 切换时漏事件
