# 五百睡觉姿势锚点 v1

状态：Maxwell 于 2026-07-30 查看 120pt 桌面预览后明确通过。

## 文件

- `generated/sleep-anchor-v1-source.png`：一次生成的原始候选。
- `sleep-anchor-v1.png`：移除背景后的透明评审图。
- `qa/120pt-review.png`：Maxwell 实际查看并通过的 120pt 桌面预览。
- `prompt.md`：本次生成提示词。
- `qa/user-acceptance.json`：真人验收记录。

## 正式接入

`tools/prepare_wubai_selected_sleep.py` 只裁掉透明边距、统一显示尺度、放入
720 × 614 公共画布并把身体底部对齐到 y=593。它不重绘、不插值，也不改变已通过
姿势。输出为预览家庭包的 `sleep_00.png`。

`sleep` 只使用这一张完整姿势锚点。睡眠中的缓慢呼吸继续由运行时以脚底锚点驱动，
避免为了细微起伏独立生成多张完整身体图片。
