# 五百 Codex Pet 动作联合审核包

日期：2026-07-30

本目录汇总五百当前全部 11 项动作。所有时间动作均为完整身体帧，不包含骨骼、
切肢体、光流、插值或局部形变。原十项动作保留 Maxwell 已通过结论。此前的
`walk v4` 已被 Maxwell 否决，当前 `walk v5` 是从真实家庭视频提取的动作原型，
只等待审核步态和节奏，不代表最终画风。

## 审核结果

| 序号 | PetsDesk 动作 | Codex 来源状态 | 播放 | 审核媒体 | 状态 |
| --- | --- | --- | --- | --- | --- |
| 01 | `idle` 安静待机 | `idle` | 8 帧，4 FPS，循环 | [动图](01-idle.gif) · [帧表](01-idle-contact-sheet.png) | Maxwell 已通过 |
| 02 | `disappointed` 短暂失落 | `failed` | 8 帧，8 FPS，单次 | [动图](02-disappointed.gif) · [帧表](02-disappointed-contact-sheet.png) | Maxwell 已通过 |
| 03 | `beg` 讨零食或求摸 | `waiting` | 8 帧，8 FPS，循环 | [动图](03-beg.gif) · [帧表](03-beg-contact-sheet.png) | Maxwell 已通过 |
| 04 | `groom` 单爪舔舐 | `running` | 8 帧，8 FPS，循环 | [动图](04-groom.gif) · [帧表](04-groom-contact-sheet.png) | Maxwell 已通过 |
| 05 | `inspect` 左右观察 | `review` | 8 帧，8 FPS，循环 | [动图](05-inspect.gif) · [帧表](05-inspect-contact-sheet.png) | Maxwell 已通过 |
| 06 | `look-at` 方向注视 | `look-row-9/10` | 16 方向，目标驱动 | [方向表](06-look-at-directions.png) | Maxwell 已通过 |
| 07 | `greet` 抬爪打招呼 | `waving` | 8 帧，10 FPS，单次 | [动图](07-greet.gif) · [帧表](07-greet-contact-sheet.png) | Maxwell 已通过 |
| 08 | `jump` 原地跳跃 | `jumping` | 8 帧，10 FPS，单次 | [动图](08-jump.gif) · [帧表](08-jump-contact-sheet.png) | Maxwell 已通过 |
| 09 | `run` 向右奔跑 | `running-right` | 16 帧，约 16.67 FPS，循环 | [动图](09-run.gif) · [帧表](09-run-contact-sheet.jpg) | Maxwell 已通过 |
| 10 | `sleep` 蜷睡 | PetsDesk 扩展 | 1 张锚点，程序呼吸 | [120pt 预览](10-sleep.png) | Maxwell 已通过 |
| 11 | `walk` 向右慢走 | 五百真实视频 | 13 帧，12 FPS，循环 | [动作原型](11-walk-video-motion-proof.gif) · [帧表](11-walk-video-motion-proof-contact-sheet.png) | 动作内部通过，等待 Maxwell 确认 |

## 已通过并锁定

- `run`：16 帧奔跑母版。
- `sleep`：睡觉姿势锚点与程序化轻微呼吸。
- `greet`：8 帧抬爪打招呼。
- `jump`：8 帧蓄力、腾空、下降和落地。
- `idle`、`disappointed`、`beg`、`groom`、`inspect` 和 `look-at`：Maxwell 在联合审核中明确通过。

原十项动作全部通过并锁定。`walk v4` 已写入用户否决记录，`walk v5` 尚未接入
正式家庭包。

## groom v2 修复

- Maxwell 要求只舔一只爪子，不要交换爪子。
- v2 源图后半段仍在擦脸时换爪，因此没有把整行当成成品。
- 最终候选只选择前四张完整身体帧，按 `0,1,2,3,3,2,1,0` 往返播放。
- 画面左侧前爪始终是活动爪，另一只前爪全程支撑。
- 删除擦脸动作，不使用插值、局部修改或肢体拼接。

## walk v4 否决结论

- 增加到 18 帧仍没有解决不自然的问题。
- 生成模型会重复后腿姿势、拉伸或压缩躯干，并把不同相位概括成相似的通用走姿。
- Maxwell 在 2026-07-30 明确表示效果仍不好，并提供新的真实慢走视频。
- v4 只保留为失败证据，不再作为审核候选。

## walk v5 真实动作原型

- 新来源是 `微信视频2026-07-30_223611_163.mp4`，真实显示五百的四拍慢走、短步幅、竖直尾巴和稳定躯干。
- 按 15 FPS 提取真实动作，选择约 1.73 至 2.60 秒的一个完整周期。
- 循环使用 13 个相位，以 12 FPS 播放，约 1.08 秒一轮。
- Apple Vision 逐帧抠出五百，程序只做共享缩放、统一画布和脚底基线对齐，没有发明中间姿势。
- 首尾差异 `89.4012`，处于普通相邻帧 `80.5940` 至 `97.5051` 的范围内。
- 当前优点是动作真实、四肢顺序正确、回环稳定。
- 当前限制是少量环境色毛边、源视频运动模糊和轻微俯视角。它还不是最终 Hatch Pet 统一画风。

## 当前结论

请先只判断 `walk v5` 的动作是否自然、节奏是否合适。动作路线确认后，再处理
边缘、视角和 Hatch Pet 统一画风，最后重新进入完整动作包的联合审核。

详细机械结果、生成母版、拆帧清单和失败重试证据保留在各动作目录的 `qa/` 与
`generated/` 中。
