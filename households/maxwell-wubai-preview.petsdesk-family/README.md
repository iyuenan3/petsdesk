# 五百单宠渲染预览包

这个家庭包只用于验证真实 PNG 在现有桌面窗口、行为和交互链路中的表现，不是 Maxwell 家正式家庭包。

当前完整姿势有两张已经由 Maxwell 确认：

- `idle_00.png` 来自 C1 站姿母版
- `sit_00.png` 来自 C1 坐姿纠偏 01

`walk_00.png` 至 `walk_11.png` 是五百慢走骨骼技术验证 v25 的历史帧。它们通过了画布、基线、相位和连通性机械检查，但因躯体—四肢割裂没有通过 Maxwell 的视觉闸门，不能作为获批动作使用。照片式完整慢走骨骼路线已经停止，见 ADR-030。

其他必备能力暂时复用站姿或坐姿，以便逐项验证渲染基础设施。站姿与坐姿通过 `tools/prepare_wubai_preview.py` 做本地缩放、统一画布和脚底基线；慢走的制作与检查命令见 `tools/README.md`。

启动预览：

```bash
PETSDESK_HOUSEHOLD=households/maxwell-wubai-preview.petsdesk-family \
PETSDESK_PNG_RENDERER=1 \
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  swift run petsdesk
```

不设置 `PETSDESK_PNG_RENDERER=1` 时仍使用原有矢量占位渲染。
