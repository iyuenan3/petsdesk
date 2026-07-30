# Walk 参考来源

## 五百身份与姿势

- `canonical-base.png`：已通过的五百 Hatch Pet C1 身份与画风基准。
- `wubai-real-face-body.jpeg`：Maxwell 提供的五百真实照片，用于脸部和身体身份。
- `wubai-real-side-markings.jpeg`：Maxwell 提供的五百真实照片，用于侧面花纹和体型。
- `wubai-real-walking.jpeg`：Maxwell 提供的五百真实行走照片，用于短步幅、身体重心和尾巴姿态。
- `wubai-real-standing-body-lock.jpeg`：由 Maxwell 提供的 `IMG_2278.jpeg` 缩放并清除元数据得到，用于锁定站立时肩胯距离、胸腹深度、骨盆宽度和短腿体型。
- `wubai-slow-walk-video-contact.jpg`：从 Maxwell 提供的 `IMG_1783.mov` 等时采样形成的内部参考图，仅用于确认慢速探索时的重心和尾巴平衡，不直接生成最终帧。
- `wubai-real-slow-walk-2026-07-30.mp4`：Maxwell 新增的 `微信视频2026-07-30_223611_163.mp4` 副本。它是当前 walk 的权威动作来源，用于锁定真实四拍落脚顺序、短步幅、躯干稳定性、近远侧肢体遮挡和竖直尾巴。
- `wubai-real-slow-walk-2026-07-30-contact-15fps.jpg`：从新视频 0.8 至 3.6 秒按 15 FPS 采样的带时间戳总览。
- `wubai-real-slow-walk-2026-07-30-6phase.jpg`：从新视频提取的六个代表相位，仅用于快速检查动作特征。
- `layout-guide-2x8.png`：PetsDesk 已验证的 2×8 排布参考，只用于输出槽位和安全边距。

## v5 真实动作原型

- 源视频 1.733333 至 2.533333 秒的 13 帧组成当前循环，2.6 秒作为回到首相位的对照帧。
- 动作按 15 FPS 采样，审核时以 12 FPS 播放，把真实步速放慢为约 1.08 秒一轮。
- Apple Vision 只负责逐帧前景分割，程序只做统一画布、共享缩放和脚底基线对齐，不插值、不补肢体、不改变姿势。
- 该版本只验证动作，不是最终 Hatch Pet 画风。环境色毛边、源视频运动模糊和轻微俯视角需要在动作确认后继续处理。

## 猫步态连续摄影

- 文件：`muybridge-cat-walk-plate-716.jpg`
- 裁剪：`muybridge-cat-walk-only.jpg`，仅保留原图第一行的六张步行相位，避开后续由走转跑的动作。
- 作者：Eadweard Muybridge
- 作品：Animal Locomotion, Plate 716, Cat; walking; change to galloping
- 来源：https://commons.wikimedia.org/wiki/File:Animal_locomotion._Plate_716_(Boston_Public_Library).jpg
- 许可：Public domain
- 用途：只参考真实猫步行时四肢支撑、摆动和身体重心变化，不复制原猫身份、摄影质感、网格、编号或背景。
