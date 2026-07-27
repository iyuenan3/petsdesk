# 交接给 Codex · petsdesk

> 2026-07-28 更新。项目已经进入 Swift/AppKit 技术原型阶段，真相源仍在 `AIREADME/`。

## 一句话

把 Maxwell 家真实的 7 猫 2 狗做成 macOS 桌面宠物。它们是纯陪伴角色，不显示 agent、任务或系统工作状态。

## 先读

1. `AIREADME/CORE.md`
2. `AIREADME/PRD.md`
3. `AIREADME/SPEC.md`
4. `AIREADME/ARCHITECTURE.md`
5. `AIREADME/DECISIONS.md` 的 ADR-014..021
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
- 单击轻回应、直线拖拽、按住往返抚摸、左右与底部 Dock 两侧收纳。
- “隐藏全部”和“全部放出”均逐只跑动；九只放出位置不同，收纳槽按完整体型避免重叠。
- “隐藏全部”开始专注，“全部放出”结束。
- 首次约 40 分钟提醒，之后约 20 分钟，参与数量从 1 递增到 9。
- 猫狗模板、个体性格、能力过滤、偏好、短期动作和定向关系。
- 激光笔、逗猫棒、飞盘和零食接口。
- 家庭包加载、坏宠物隔离、路径、schema、PNG alpha、尺寸、能力和关系校验。
- `Application Support/petsdesk/overrides.json` 本地覆盖。
- 锁屏与系统睡眠暂停舞台和专注计时。
- 41 项自动化测试、进程内 AppKit 输入自检和目标机 WindowServer 全过程窗口采样。

## 不能宣称已经完成

- Computer Use 的真实鼠标验收尚未完成。当前 Mac 已锁定，且首次辅助功能与屏幕录制权限需要 Maxwell 本人确认。
- 宠物窗口之外的跨 app 点击、滚轮穿透与宠物窗口不抢焦点尚未最终人工验证。
- panel 不抢焦点、Space 与显示器热插拔尚未人工验证。
- 单屏全屏视频保护和多屏空闲屏迁移已移到 Next，不是当前 MVP。
- 正式 PNG 动画、分层渲染和逐帧 alpha 命中尚未实现。
- 九只占位角色尚未跑 `powermetrics`，没有功耗结论。
- 没有任何正式宠物图片、名字、性格或关系数据。

## 下一步顺序

### 1. 目标机窗口验收

Maxwell 解锁 Mac 并完成一次 ChatGPT Computer Use 的辅助功能与屏幕录制授权后，用当前占位宠物完成：

- 先按 `tools/README.md` 启动 `PetsDeskInteractionProbe` 和固定世界的 petsdesk。
- Finder、浏览器和编辑器下，宠物小窗口之外的点击与滚轮穿透。
- 单击出现轻回应，直线拖动能移动，按住往返移动能连续抚摸。
- 点宠物不切走当前工作 app。探针的 active、key 和 first responder 状态必须保持。
- 两只占位宠物重叠时上层优先。
- 拖到三类边缘后仍能从露出的部分拎回来。
- 隐藏全部与全部放出的逐只过渡没有视觉重叠。
- 内屏加外接屏、分辨率变化和热插拔。

结果写入 `AIREADME/CHANGELOG.md`。遇到系统版本回归先按 `AIREADME/MEMORY.md` 做最小 panel 复现。

隐藏重叠已有自动证据：`PetsDeskEventDriver overlap-check petsdesk 15` 在目标机连续 515 次采样中保持 9 个窗口且零相交。解锁后只需补视觉节奏确认，不重复证明窗口几何。

### 2. 功耗与可见性

- 边缘休息、用户活跃和无人放风三档 display link 帧率。
- panel 不可见或无可用显示器时暂停。
- 使用 `powermetrics` 在目标 MacBook 记录九只活动和全员隐藏结果。

### 3. 正式素材评审

这一阶段需要 Maxwell 在场，不要夜间自行定稿宠物形象。

先收每只 3 至 5 张真实参考照，尤其是全身侧面、正面、坐姿、睡姿和特征特写。选择一只高辨识度宠物做三种同姿态试片，在真实壁纸和实际显示高度下比较：

1. 不看名字能否认出
2. 连续派生时花色与体型是否稳定
3. 能否扩展到九只不同花色与两只狗
4. Maxwell 是否真的想伸手撸

画风定稿前不要批量生成九只。不得编造宠物名字、花色、性格或关系。

### 4. PNG 动画渲染

画风定稿后，把 `PetStage` 的矢量占位 view 替换为家庭包图像渲染：

- `baseHeight` 与脚底锚点
- 帧动画与水平翻转
- 图层动画
- 当前帧 alpha 命中
- 帧与掩码缓存

## 文档纪律

- 架构或选型变化：更新 `AIREADME/ARCHITECTURE.md`，并追加 ADR。
- 家庭包或本地覆盖格式变化：更新 `AIREADME/SPEC.md`。
- 实际踩坑：追加 `AIREADME/MEMORY.md`。
- 里程碑和人工验收：更新 `AIREADME/CHANGELOG.md`。
- 中文产出不使用破折号字符。
