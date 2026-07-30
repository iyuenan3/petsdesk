# 五百单宠渲染预览包

这个家庭包只用于验证真实 PNG 在现有桌面窗口、行为和交互链路中的表现，不是 Maxwell 家正式家庭包。

这个预览包已接入 Maxwell 确认的 Hatch Pet 完整动作母版：

- `idle_00.png` 至 `idle_07.png` 是安静呼吸与眨眼
- `sit_00.png` 来自 C1 坐姿纠偏 01
- `sleep_00.png` 来自睡觉姿势锚点 v1
- `greet_00.png` 至 `greet_07.png` 是抬爪打招呼
- `jump_00.png` 至 `jump_07.png` 是原地跳跃
- `disappointed_00.png` 至 `disappointed_07.png` 是短暂失落
- `beg_00.png` 至 `beg_07.png` 是讨食或求摸
- `groom_00.png` 至 `groom_07.png` 是只舔同一只前爪
- `inspect_00.png` 至 `inspect_07.png` 是观察与歪头
- `look_at_00.png` 至 `look_at_15.png` 是顺时针 16 方向视线

`run_00.png` 至 `run_15.png` 是 Maxwell 于 2026-07-30 定稿的五百奔跑循环。
它来自 `petsdesk-run-16f-v2-full-cycle` 的首尾修复版，保留已知的相位跨度不均
警告，但已通过最终真人观感选择。该动作只对应 `run`，不替代 `walk`。

`walk_00.png` 至 `walk_11.png` 是五百慢走骨骼技术验证 v25 的历史帧。它们通过了画布、基线、相位和连通性机械检查，但因躯体与四肢割裂没有通过 Maxwell 的视觉闸门，不能作为获批动作使用。当前 `walk` 只用获批站姿作为静态安全回退，因此移动时会平移。照片式完整慢走骨骼路线已经停止，见 ADR-030。

睡觉姿势通过 `tools/prepare_wubai_selected_sleep.py` 做确定性裁切、缩放和底部
对齐，睡眠呼吸继续由运行时驱动。其他必备能力暂时复用站姿或坐姿，以便逐项验证
渲染基础设施。坐姿通过 `tools/prepare_wubai_preview.py` 做本地缩放、统一画布
和脚底基线；正式奔跑帧通过 `tools/prepare_wubai_selected_run.py` 放入同一公共
画布；其余获批 Hatch 动作通过 `tools/prepare_wubai_hatch_actions.py` 确定性安装。

启动预览：

```bash
PETSDESK_HOUSEHOLD=households/maxwell-wubai-preview.petsdesk-family \
PETSDESK_PNG_RENDERER=1 \
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  swift run petsdesk
```

不设置 `PETSDESK_PNG_RENDERER=1` 时仍使用原有矢量占位渲染。

轮播全部获批动作：

```bash
PETSDESK_HOUSEHOLD=households/maxwell-wubai-preview.petsdesk-family \
PETSDESK_PNG_RENDERER=1 \
PETSDESK_TEST_FREEZE_WORLD=1 \
PETSDESK_PREVIEW_ACTIONS=idle,run,greet,jump,disappointed,beg,groom,inspect,look-at,sleep \
PETSDESK_PREVIEW_ACTION_SECONDS=2.5 \
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  swift run petsdesk
```

预览 `look-at` 时，五百会根据鼠标相对位置切换 16 个方向。环境变量未设置时，
`idle`、`run`、`sleep` 和 `groom` 由正常行为系统调用，其余动作暂不参与随机评分。
