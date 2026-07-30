# petsdesk 目标机诊断工具

这些工具只用于开发和验收，不进入正式 app。

## 五百预览帧归一化

`prepare_wubai_preview.py` 只处理已经由 Maxwell 批准的 C1 站姿和坐姿，统一缩放、公共画布与脚底基线，不调用图片生成。

```bash
/path/to/python3 tools/prepare_wubai_preview.py \
  --standing assets/trials/wubai/shortlist/c1-tactile-primary.png \
  --sitting assets/trials/wubai/consistency/c1-sit-correction-01.png \
  --output \
    households/maxwell-wubai-preview.petsdesk-family/pets/wubai/frames
```

## 五百已选奔跑循环归一化

`prepare_wubai_selected_run.py` 将 Maxwell 选定的 16 帧首尾修复版放入 720×614
公共画布。它保留源动作顺序、帧数和空间偏移，不生成、插值或删减姿势。

```bash
/path/to/bundled/python3 tools/prepare_wubai_selected_run.py \
  --input \
    assets/trials/wubai/petsdesk-run-16f-v2-full-cycle/frames-seam-fixed \
  --output \
    households/maxwell-wubai-preview.petsdesk-family/pets/wubai/frames
```

输出为 `run_00.png` 至 `run_15.png`。家庭包按约 16.67 FPS、960 毫秒循环和
115pt/s 基准移动速度播放。

## 五百已选睡觉姿势归一化

`prepare_wubai_selected_sleep.py` 将 Maxwell 通过的单张睡觉姿势锚点放入
720 × 614 公共画布，并把身体底部对齐到 y=593。它不重绘或插值，睡眠呼吸由
运行时继续驱动。

```bash
/path/to/bundled/python3 tools/prepare_wubai_selected_sleep.py \
  --input assets/trials/wubai/sleep-anchor-v1/sleep-anchor-v1.png \
  --output \
    households/maxwell-wubai-preview.petsdesk-family/pets/wubai/frames/sleep_00.png
```

## 五百获批 Hatch 动作安装

`prepare_wubai_hatch_actions.py` 读取 `action-map.json` 中全部已通过母版，把七条
时间动作与 16 张方向帧安装到五百预览家庭包。它对 192 × 208 完整身体单元格使用
共享缩放和水平注册，从原始 Hatch 图集提取方向帧，不读取带标签的 QA 大图。

```bash
/path/to/bundled/python3 tools/prepare_wubai_hatch_actions.py \
  --action-pack assets/trials/wubai/hatch-pet-action-pack-v1 \
  --output \
    households/maxwell-wubai-preview.petsdesk-family/pets/wubai/frames
```

脚本拒绝未通过的母版、缺帧、错误画布、空帧和触碰目标画布边缘的输出。它不生成、
插值、切肢体或做局部形变。

## Hatch Pet 可变帧动作评审

`build_hatch_action_review.py` 为一条 PetsDesk 高帧母版生成原尺寸 GIF、120pt Retina
GIF、接触表和相邻帧差异报告。它只读取已经由 Hatch Pet 拆出的完整身体透明帧，
不生成、插值或改变动作。

```bash
/path/to/bundled/python3 tools/build_hatch_action_review.py \
  --frames assets/trials/wubai/hatch-pet-action-pack-v1/actions/waving/frames \
  --output assets/trials/wubai/hatch-pet-action-pack-v1/actions/waving/qa \
  --name wubai-greet-v1 \
  --fps 10 \
  --expected-frames 8
```

## 五百二维骨骼慢走

这一管线已经停止，只保留用于复现 ADR-030 的失败试验；不得把输出当成获批素材。当前脚本对应 v26 的 C1 四肢重拆，PetsDesk 运行时仍只加载输出的 PNG。

```bash
/path/to/bundled/python3 tools/prepare_wubai_bone_rig.py \
  --source assets/trials/wubai/bone-rig-source/wubai-rig-source-v1.png \
  --c1 assets/trials/wubai/shortlist/c1-tactile-primary.png \
  --output assets/trials/wubai/bone-rig-source/components

blender --background \
  --python tools/wubai_layered_bone_walk.py -- \
  --components assets/trials/wubai/bone-rig-source/components \
  --output assets/trials/wubai/bone-walk-v26 \
  --debug-limbs

/path/to/bundled/python3 tools/build_animation_review.py \
  --frames assets/trials/wubai/bone-walk-v26/frames \
  --output assets/trials/wubai/bone-walk-v26 \
  --name wubai-layered-bone-walk-v26

# v25 的机械检查保留为历史证据；通过不代表真人观感通过。
/path/to/bundled/python3 tools/verify_wubai_bone_walk.py \
  --frames assets/trials/wubai/bone-walk-v25/frames \
  --manifest \
    households/maxwell-wubai-preview.petsdesk-family/pets/wubai/pet.json
```

`--debug-limbs` 会把四条腿分别输出到 `limb-debug/`，用于检查腕、跗、脚掌和腿宽变化。检查器负责统一画布、脚底基线、显著 alpha 连通体、猫科侧序、左右腿前后互换、轮廓面积与 `speed`/步幅换算；它不能判断材质连续、内部切片或真实动作。完整结论见 ADR-030。

## Desktop interaction probe

`PetsDeskInteractionProbe.swift` 提供一个受控的底层窗口，显示：

- 按钮实际收到的点击次数
- 滚轮实际到达底层窗口的次数与累计方向
- 文本框是否仍持有输入焦点
- 探针 app 是否仍是 active app 与 key window

编译并启动：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcrun swiftc \
  -parse-as-library \
  -framework AppKit \
  tools/PetsDeskInteractionProbe.swift \
  -o /private/tmp/petsdesk-interaction-probe

/private/tmp/petsdesk-interaction-probe
```

Computer Use 需要可定位的 macOS bundle。组装本地验收包：

```bash
mkdir -p .build/PetsDeskInteractionProbe.app/Contents/MacOS
cp tools/PetsDeskInteractionProbe-Info.plist \
  .build/PetsDeskInteractionProbe.app/Contents/Info.plist
cp /private/tmp/petsdesk-interaction-probe \
  .build/PetsDeskInteractionProbe.app/Contents/MacOS/PetsDeskInteractionProbe

.build/PetsDeskInteractionProbe.app/Contents/MacOS/PetsDeskInteractionProbe
```

另开终端，以固定世界和输入日志启动 petsdesk：

```bash
PETSDESK_TEST_FREEZE_WORLD=1 \
PETSDESK_DEBUG_INPUT=1 \
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  swift run petsdesk
```

真实鼠标验收顺序：

1. 点击未被宠物覆盖的按钮，计数增加。
2. 把一只宠物拖到按钮上，确认它随指针移动。
3. 点击宠物覆盖处，宠物出现轻回应，底层按钮计数不增加。
4. 把宠物拖走，再点击原位置，按钮计数增加。
5. 聚焦文本框，输入 `A`，点击宠物后输入 `B`，文本框应得到 `AB`，探针不应收到 `resigned-active`。
6. 按住宠物身体约 0.18 秒后小范围左右往返，宠物连续出现抚摸反馈，但位置不随指针移动。
7. 重新快速直线拎动，确认越过约 24 点时直接开始拖拽，不先闪爱心。
8. 拖宠物到左侧、右侧和 Dock 两侧，确认半个头可见且能重新拎出。
9. 分别执行“隐藏全部”和“全部放出”，确认逐只跑动；隐藏后宠物可局部贴贴，但身体和头部核心不能大面积覆盖。
10. 在滚轮区域滚动，确认计数增加，文本框焦点保持不变。
11. 把至少三只宠物逐一拖到同一侧边位置，确认后来者就近寻找紧凑槽位；已经藏好的宠物不跳动，彼此可贴贴但不能大面积覆盖。

## Event driver

`PetsDeskEventDriver.swift` 用于查看 petsdesk 窗口边界，并在系统允许发送合成事件时执行点击、拖拽和往返抚摸。运行 `petsdesk-event-driver` 不带参数可查看完整用法。

查看当前内屏拓扑、当前 Space 的窗口 owner，以及所有 Space 中的 petsdesk 窗口：

```bash
/private/tmp/petsdesk-event-driver displays
/private/tmp/petsdesk-event-driver owners
/private/tmp/petsdesk-event-driver windows petsdesk
/private/tmp/petsdesk-event-driver windows-all petsdesk
```

连续检查实际宠物小窗口是否相交：

```bash
/private/tmp/petsdesk-event-driver overlap-check petsdesk 15
```

输出中的 `min-windows` 和 `max-windows` 都应为 9，`overlap` 应为 `false`。全屏被动舞台会被尺寸过滤，不参与重叠判断。

`overlap-check` 是 ADR-023 阶段的严格完整窗口历史诊断。当前自由活动和边缘收纳都允许耳朵、尾巴、四肢和贴贴部分重叠，应使用身体核心检查：

```bash
/private/tmp/petsdesk-event-driver body-overlap-check petsdesk 30
```

这个命令以每个小窗口短边的 24% 作为最小社交身体核心，并保留 3 点 WindowServer 取整容差。输出中的 `body-overlap` 应为 `false`；普通窗口相交不会被当成失败。

2026-07-28 目标机验收结果：

- Computer Use 直接点击探针底层按钮，计数从 13 增加到 14。
- Maxwell 已完成旧版的基础点击、拖拽、覆盖优先、底层恢复和焦点保持验收，并发现旧手势存在“小幅移动不能连续抚摸、拖拽会误闪爱心”的问题；上述第 6、7 步用于复验修订后的 0.18 秒加轨迹折返仲裁。
- 最终候选的进程内真实窗口事件自检记录到 1 次单击回应、一次按住往返的 4 次连续反馈，以及完全没有抚摸事件的完整拖拽链。
- `overlap-check petsdesk 15` 解锁后复验采样 582 次，`min-windows=9`、`max-windows=9`、`overlap=false`。
- `body-overlap-check petsdesk 30` 对自由活动复验采样 1135 次，始终观察到 9 个窗口且 `body-overlap=false`。

## Resource baseline

三个测试环境变量只用于诊断：

```bash
# 用户活跃，普通陪伴
PETSDESK_TEST_ACTIVITY=active \
PETSDESK_DEBUG_PERFORMANCE=1 \
  .build/release/petsdesk

# 键鼠闲置，自由活动
PETSDESK_TEST_ACTIVITY=inactive \
PETSDESK_DEBUG_PERFORMANCE=1 \
  .build/release/petsdesk

# 全员隐藏，边缘休息
PETSDESK_TEST_START_HIDDEN=1 \
PETSDESK_TEST_ACTIVITY=active \
PETSDESK_DEBUG_PERFORMANCE=1 \
  .build/release/petsdesk
```

使用同一 Release 构建采样：

```bash
top -l 11 -s 1 -pid <PID> -stats pid,cpu,mem,threads,time
top -l 6 -s 1 -pid <PID> -stats pid,cpu,mem,power
```

2026-07-28 目标 MacBook 占位角色结果：

| 状态 | CPU | 内存 | `top` 相对 `POWER` |
|---|---:|---:|---:|
| 用户活跃 | 约 4.1% | 21 MB | 约 3.5 |
| 闲置自由活动 | 约 5.5% | 20 至 21 MB | 约 5.9 |
| 全员隐藏 | 约 0.35% | 18 MB | 中位数约 0.1 |

`POWER` 是 macOS `top` 的相对影响指标，不是瓦特。正式动画素材接入后必须重跑 CPU、GPU、内存和电量。

## 真实宠物视频前景分割

`extract_pet_foreground.swift` 使用 macOS Apple Vision 的前景实例分割，把真实宠物
视频帧输出为带透明通道的 PNG。它只分割前景，不插值、不改变姿势。

当前 macOS 26 环境需要使用 Xcode 自带且与 SDK 匹配的 Swift 编译器：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcrun swiftc \
  -parse-as-library \
  -module-cache-path /private/tmp/petsdesk-swift-module-cache \
  tools/extract_pet_foreground.swift \
  -o /private/tmp/petsdesk-extract-pet-foreground
```

处理单帧或多组输入输出：

```bash
/private/tmp/petsdesk-extract-pet-foreground \
  input-01.png output-01.png \
  input-02.png output-02.png
```

Vision 的前景模型需要访问系统机器学习资源。在受限沙箱中可能出现 ANE 模型加载
失败，应用侧或本机终端应在正常 macOS 权限环境中运行。
