# 五百向右跑动 16 帧候选自审

结论：`diagnostic-pass / production-fail`

通过项：

- v2 有且只有8张完整、分离的中间姿势。
- 色键提取成功，结构检查无错误或警告。
- 五百的折耳、圆脸、白鼻梁、经典漩涡纹、敦实体型与粗环纹尾保持稳定。
- 未发现额外肢体、断肢、明显融合脚掌或裁切。
- 16帧与8帧使用相同的1056ms循环时长，没有用单纯减小时长冒充流畅度提升。
- 没有使用光流、帧融合或骨骼拼接。

阻塞项：

- M7 没有充分向 K0 的水平伸展姿势过渡。
- M7 到 K0 仍是全循环最大视觉跳变，循环接缝不满足正式素材要求。
- 两轮整行生成分别在不同配对位置失去精确中间态，说明当前提示词约束方式不能稳定收敛。

证据：

- `previews/running-right-ab.gif`
- `previews/running-right-8-uniform.gif`
- `previews/running-right-16-uniform.gif`
- `qa/candidate-16-contact-sheet.jpg`
- `qa/midpoints-review.json`
- `qa/ab-report.json`
