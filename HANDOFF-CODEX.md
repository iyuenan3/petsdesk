# 交接给 Codex · petsdesk

> 2026-07-30 更新。项目已经进入 Swift/AppKit 技术原型阶段，真相源仍在 `AIREADME/`。

## 一句话

把 Maxwell 家真实的 7 猫 2 狗做成 macOS 桌面宠物。它们是纯陪伴角色，不显示 agent、任务或系统工作状态。

## 先读

1. `AIREADME/CORE.md`
2. `AIREADME/PRD.md`
3. `AIREADME/SPEC.md`
4. `AIREADME/ARCHITECTURE.md`
5. `AIREADME/DECISIONS.md` 的 ADR-014..037
6. `AIREADME/ROADMAP.md`

## 当前代码

分支：`codex/overnight-foundation`

模块：

- `PetsDeskCore`：家庭包、校验、本地覆盖、行为、关系、专注会话和共享模拟世界。
- `PetsDeskApp`：菜单栏 app、每显示器被动舞台、每宠物小型交互窗口、占位宠物、拖拽、抚摸、收纳、道具和系统生命周期。
- `PetsDeskValidate`：家庭包命令行校验器。
- `PetsDeskCoreTests`：不依赖真实等待和随机碰运气的核心测试。

运行：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift run petsdesk
```

在 Codex 受限执行环境中，SwiftPM 的二次沙箱需要获批的外部执行和 `/tmp` 模块缓存，详见 `AIREADME/MEMORY.md`。这是执行环境问题，不是项目要求。

## 已经做到

- 未提供家庭包时启动 7 只矢量占位猫和 2 只矢量占位狗。
- 每块显示器一个永久穿透的被动舞台，每只宠物一个紧凑 nonactivating 交互窗口，所有窗口共享同一个世界。
- 启动默认全部放出。
- 用户活跃时降低活动倾向，闲置达到可配置阈值后提高活动倾向，默认 5 分钟。
- 单击轻回应、0.18 秒延时仲裁的拖拽与抚摸、左右与底部 Dock 两侧收纳。
- 自由活动使用身体核心碰撞，允许耳朵、尾巴、四肢和贴贴打闹部分重叠，不允许身体中心长期叠在一起。
- “隐藏全部”和“全部放出”均逐只跑动；九只放出位置不同，批量与手动收纳都保护身体核心但允许头部和肢体贴贴，手动同点拖入使用就近紧凑槽位。
- “隐藏全部”开始专注，“全部放出”结束。
- 首次约 40 分钟提醒，之后约 20 分钟，参与数量从 1 递增到 9。
- 猫狗模板、个体性格、能力过滤、偏好、短期动作和定向关系。
- 激光笔、逗猫棒、飞盘和零食接口。
- 家庭包加载、坏宠物隔离、路径、schema、PNG alpha、尺寸、能力和关系校验。
- 显式预览开关下的数据驱动 PNG/CALayer 渲染：帧序列、水平翻转、当前帧 alpha 命中、缓存和程序化轻微呼吸。
- 五百单宠内部预览包：十项获批动作共用 720 × 614 画布和脚底锚点，默认显示高度 120pt；16 方向 `look-at` 可根据鼠标位置选帧。
- 五百慢走 v1...v27 骨骼试验链已归档，照片式完整慢走骨骼生产路线按 ADR-030 停止。ADR-032 的九帧完整身体 v2 虽通过单帧和机械自审，但已被 Maxwell 以循环不连贯、帧数不足否决。ADR-033 的 RIFE 18 帧诊断又在前腿换重心区间出现半只脚和残影，单张新增交叉步姿势发生相位倒退；两者均被 Codex 自审淘汰，未写入项目候选目录。
- ADR-036 已把后续内容生产统一切换到 Hatch Pet 完整身体动作行。`codex-pet-v0` 是不可覆盖基线，`hatch-pet-action-pack-v1` 逐动作保存 PetsDesk 可变帧母版；禁止继续骨骼、切腿、光流和自动补间。
- ADR-037 已把十项获批动作接入五百预览家庭包。当前行为系统自然调用 `idle`、`run`、`sleep` 和 `groom`，其余动作先由通用预览环境变量轮播，不提前扩张行为评分。
- 当前开发机已卸载 Blender 5.2.0，并删除项目专用 RIFE 临时目录。仓库中的旧 `.blend`、骨骼脚本和失败帧只用于历史复盘，不应尝试执行；`ffmpeg`、Python 和 Hatch Pet 依赖继续保留。
- ADR-034 的三组件专用 2D 源只隔离验证前腿交叉。v5 为 24 帧、24fps，每条腿六个控制点、五段定长变形；机械与逐帧自审通过，但 Maxwell 判定运动仍不自然，并指出近侧外腿层级错误。v6...v8 修正或诊断层级后仍无法弥补肩胛、躯干承重、骨盆和后腿缺失，该实验已关闭。
- 位移动画按实际窗口速度相对 manifest `speed` 连续调整播放速率；v25 换算为 39.70pt/s，预览声明 `speed=40`。
- `Application Support/petsdesk/overrides.json` 本地覆盖。
- 锁屏与系统睡眠暂停舞台和专注计时。
- 55 项自动化测试、进程内 AppKit 输入自检和目标机 WindowServer 全过程窗口采样。
- 目标机真实鼠标已验证宠物单击和拖拽；Maxwell 已确认 0.18 秒加轨迹折返仲裁解决小幅移动不能连续抚摸、拖拽误闪爱心的问题。独立探针已验证宠物覆盖处优先、移开后底层按钮恢复点击，以及文本焦点仍留在工作窗口。
- 底层滚轮探针连续收到 650 次事件；切换到另一个 Space 后宠物仍可交互且原 app 保持 frontmost。
- 三档资源基线：用户活跃约 4.1% CPU / 21 MB，闲置自由活动约 5.5% / 20 至 21 MB，全员隐藏约 0.35% / 18 MB。

## 不能宣称已经完成

- 当前没有外接显示器，热插拔未做实机验收，只完成显示器新增、移除和尺寸变化模型测试。
- 单屏全屏视频保护和多屏空闲屏迁移已移到 Next，不是当前 MVP。
- 五百仍没有最终验收的走路循环。不得把 v25/v27 骨骼机械闸门、九帧完整身体 v2、RIFE 18 帧诊断或前腿交叉 v5...v8 称为正式素材。不继续自动补帧、批量生图或孤立调前腿。预览家庭包的 `walk` 当前只是获批站姿的静态安全回退。
- 正式九宠动画包尚未实现。眨眼、耳朵、尾巴等可见解剖变化也按 Hatch Pet 完整身体帧处理，不再建立骨骼或肢体图层。
- `top` 资源与相对 `POWER` 基线已完成，正式动画的 GPU、瓦特和真实电量仍需重跑。
- 没有任何正式宠物图片、名字、性格或关系数据。

## 下一步顺序

### 1. 补齐剩余平台场景

目标机基础输入、滚轮和 Space 已在 2026-07-28 通过。后续只补尚未覆盖的系统场景：

- 两只占位宠物重叠时上层优先。
- 内屏加外接屏、分辨率变化和热插拔。

结果写入 `AIREADME/CHANGELOG.md`。遇到系统版本回归先按 `AIREADME/MEMORY.md` 做最小 panel 复现。

当前证据：Computer Use 直接把探针底层按钮计数从 13 增加到 14；底层滚轮计数达到 650；跨 Space 后宠物继续接收真实鼠标且原 app 保持 frontmost；进程内真实窗口事件覆盖单击、连续抚摸与完整拖拽；`overlap-check petsdesk 15` 的收纳复验连续 582 次保持 9 个窗口且完整窗口零相交；`body-overlap-check petsdesk 30` 的自由活动复验连续 1135 次保持 9 个窗口且身体核心零次深度侵入。

### 2. 功耗与可见性

- 边缘休息、用户活跃和无人放风三档 display link 帧率。
- panel 不可见或无可用显示器时暂停。
- 当前占位角色已用 `top` 记录 CPU、内存和相对 `POWER`；正式动画接入后补 GPU、瓦特和真实电量。

### 3. 正式素材评审

这一阶段需要 Maxwell 在场，不要夜间自行定稿宠物形象。

先收每只 3 至 5 张真实参考照，尤其是全身侧面、正面、坐姿、睡姿和特征特写。选择一只高辨识度宠物做三种同姿态试片，在真实壁纸和实际显示高度下比较：

1. 不看名字能否认出
2. 连续派生时花色与体型是否稳定
3. 能否扩展到九只不同花色与两只狗
4. Maxwell 是否真的想伸手撸

画风定稿前不要批量生成九只。不得编造宠物名字、花色、性格或关系。

五百已于 2026-07-28 完成首只试片闸门：

- 已检查 52 张真实照片并建立视觉特征基线。
- 第一轮 C 锁为 Maxwell 家庭包唯一 C1 画风母版，第二轮 A 仅作 120pt 可读性参考。
- 首张正面坐姿一致性由 Maxwell 确认通过。
- 后续采用 Hatch Pet 完整身体动作行，一次只完善并验收一个动作，不批量重做整包。
- 证据与提示词位于 `assets/trials/wubai/`，正式决策见 ADR-027。

### 4. 五百动作桌面验收与行为接线

十项动作已接入家庭包，当前不要再回到骨骼、局部绑定或自动补帧路线：

1. 先由 Maxwell 验收实际桌面比例、动作切换、循环节奏、鼠标视线跟随，以及拖拽和隐藏能否正确打断轮播。
2. 验收后重跑单宠正式 PNG 的 CPU、GPU、内存和电量，不能沿用九只矢量占位的结论。
3. 单独讨论 `greet`、`jump`、`disappointed`、`beg`、`inspect` 和 `look-at` 的触发条件、冷却与中断规则，再扩充行为枚举和评分。
4. `walk` 仍是独立缺口。后续只能沿 Hatch Pet 完整身体帧路线逐项制作，不用已通过的 `run` 冒充慢走。

当前预览启动：

```bash
PETSDESK_HOUSEHOLD=households/maxwell-wubai-preview.petsdesk-family \
PETSDESK_PNG_RENDERER=1 \
PETSDESK_TEST_FREEZE_WORLD=1 \
PETSDESK_PREVIEW_ACTIONS=idle,run,greet,jump,disappointed,beg,groom,inspect,look-at,sleep \
PETSDESK_PREVIEW_ACTION_SECONDS=2.5 \
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  swift run petsdesk
```

不设置 `PETSDESK_PNG_RENDERER=1` 时仍显示原九只矢量占位。

## 文档纪律

- 架构或选型变化：更新 `AIREADME/ARCHITECTURE.md`，并追加 ADR。
- 家庭包或本地覆盖格式变化：更新 `AIREADME/SPEC.md`。
- 实际踩坑：追加 `AIREADME/MEMORY.md`。
- 里程碑和人工验收：更新 `AIREADME/CHANGELOG.md`。
- 中文产出不使用破折号字符。
