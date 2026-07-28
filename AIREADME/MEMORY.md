# MEMORY · petsdesk（append-only）

> 每条 = 现象 + 根因 + 结论 / 避免。踩坑与事故记这里，决策记 DECISIONS。

## 2026-07-28 · SwiftPM 在受限执行环境内二次沙箱失败

**现象**：`swift test` 在 Codex 的 workspace 沙箱中报模块缓存写入失败，改到 `/tmp` 后又出现 `sandbox-exec: Operation not permitted`。

**根因**：SwiftPM 会启动自己的构建沙箱，并写入 Xcode 与 Clang 模块缓存。外层受限沙箱不允许这层嵌套行为。

**结论**：在本地开发机直接运行不受影响。Codex 环境需要使用完整 Xcode `DEVELOPER_DIR`、把缓存放到 `/tmp`，并以获批的非沙箱命令运行测试。不得把这个环境问题误判为项目编译失败。

## 2026-07-28 · `main.swift` 与 `@main` 冲突

**现象**：SwiftPM 报错：`'main' attribute cannot be used in a module that contains top-level code`，文件中明明只有声明。

**根因**：可执行 target 中名为 `main.swift` 的文件本身被 Swift 当作顶层入口，同时文件又使用 `@main`，形成两个入口语义。

**结论**：入口文件改名为 `PetsDeskApplication.swift`，保留 `@main`。以后不要把含 `@main` 的文件命名为 `main.swift`。

预期最先踩到的几个坑（**未验证，属预判不属记录**，真踩到后按格式改写成正式条目）：
- 生图模型派生帧时花色位置漂移（预判缓解见 ADR-007）
- 全屏透明 panel 在多显示器 / 外接屏热插拔时坐标系错乱
- `hitTest` 用 alpha 掩码时，Retina 缩放导致命中判定与视觉偏移
- 可见性检测选型：`NSWorkspace` 其实**没有**全屏应用 / 屏幕共享 / 锁屏的通知（只有 `activeSpaceDidChange`）。预定方案 = `NSWindow.occlusionState` + displayLink 自动挂起 + `com.apple.screenIsLocked`（走 `DistributedNotificationCenter`），别再往 `NSWorkspace` 上找
- **外部风险**：macOS 26 系列上「透明区域点击穿透」与「borderless 窗口可点性」这两条 OS 行为已回归过不止一次（社区报告：26.3 RC 破坏 → 26.3 正式修复 → 26.4 beta 复发；同批报告里去掉 `.titled` 的窗口不可点，正命中本项目的 `.borderless` 配置）。开发机当前 26.5.2。
  **结论：M3 一旦失败，先验 OS 行为（最小复现一个空的透明 panel / 换一版系统）再查自己的代码。** 这条属外部风险，不进 ARCHITECTURE 正文。

## 2026-07-28 · 整屏鼠标门控识别到了宠物，但按下事件没有进入 responder 链

**现象**：目标机日志持续输出 `hit-route <display>:<pet-id>`，证明当前鼠标位置、屏幕坐标和宠物外形命中都正确；用户单击和拖动仍完全无效，宠物 view 的 `mouseDown` 没有被调用。把 borderless panel 改成 titled full-size panel、允许成为 key window后仍然无效。

**根因**：ADR-020 把“命中识别正确”误当成“整屏 panel 能在同一次交互前可靠地从穿透切成接收事件”。目标机证明确实存在窗口级事件入口问题。`NSView.hitTest` 只在事件已经进入本窗口后决定 responder，无法修复窗口根本没收到事件的情况。

**结论**：不要继续给整屏 `ignoresMouseEvents` 门控叠加补丁。渲染和世界状态可以共享，输入窗口不必共享。改为每显示器一个永久穿透的被动舞台，加每宠物一个紧凑 nonactivating 交互窗口，见 ADR-021。

## 2026-07-28 · Computer Use 首次验收受系统权限与锁屏状态约束

**现象**：Computer Use MCP 客户端可以连接并列出工具，但 `get_app_state` 先等待 ChatGPT Computer Use 的辅助功能与屏幕录制权限；锁屏后的两次独立重试都在 `list_apps` 阶段明确拒绝，并要求用户手动解锁。

**根因**：屏幕内容与真实鼠标控制是 macOS 保护能力，首次授权和解锁必须由用户本人完成，不能由被控制程序代替确认。

**结论**：夜间无人值守时先完成核心测试、进程内窗口事件自检、窗口拓扑检查和独立交互探针。最终 Computer Use 验收必须在用户解锁 Mac 并完成一次系统授权后补跑，不得把“工具已连接”写成“真实桌面鼠标已验收”。

## 2026-07-28 · titled panel 会把底部半隐藏窗口自动抬回屏幕

**现象**：共享世界和 2056 × 1329 逐帧测试都认为九只不重叠，但 WindowServer 采样发现底部窗口停在 y=1208，并与左下角窗口相交。模型要求的底部位置应接近 y=1304。

**根因**：为了保证 macOS 26 上可点击，宠物 panel 使用 titled + full-size 样式。AppKit 默认会约束这种窗口留在可见区域，`setFrame` 给出的负 y 内容坐标被系统改写。模型坐标正确，实际窗口坐标错误。

**结论**：宠物专用 `PetStagePanel` 必须覆盖 `constrainFrameRect` 并原样返回目标 frame。边缘隐藏不能只测模型；至少要用 Core Graphics 或 Computer Use 检查 WindowServer 的最终矩形和过渡过程。修复后连续 515 次实际窗口采样零相交，底部窗口恢复到 y=1302/1304。

## 2026-07-28 · 命令行 AppKit 程序需要 bundle 才能被 Computer Use 定位

**现象**：直接运行 `/private/tmp/petsdesk-interaction-probe` 时，Computer Use 的 `list_apps` 与 `get_app_state` 无法按路径或进程名定位它。相同二进制放入带 `CFBundleIdentifier` 的临时 `.app` 后，工具立即列出 `com.petsdesk.interaction-probe`，并能读取按钮、文本框、焦点状态和截图。

**根因**：Computer Use 按 macOS 应用注册与 bundle 标识建立控制会话，普通命令行进程即使创建了 AppKit 窗口，也不等于可定位的应用目标。

**结论**：目标机 UI 工具若需要 Computer Use 直接控制，应以最小 `.app` 验收包启动。验收包可以放在被忽略的 `.build/`，不必把辅助应用打进正式产品。不要因 `CGWindowList` 能看到窗口，就推断 Computer Use 一定能按可执行文件路径找到它。

## 2026-07-28 · 目标机基础输入证据需要分层记录

**现象**：单一工具无法一次证明所有跨进程行为。Computer Use 可以直接点击探针并读取计数变化；真实鼠标最适合确认宠物覆盖优先与手感；进程内窗口事件可以稳定重放按住往返；WindowServer 采样适合证明隐藏全过程窗口几何。

**根因**：跨应用点击、手势分类、焦点保持和窗口相交分别发生在 WindowServer、AppKit responder、业务状态机与人眼感知的不同层。

**结论**：以后目标机输入回归继续使用四层证据：Computer Use 或真人鼠标验证跨应用结果，`PETSDESK_DEBUG_INPUT` 记录 responder 与业务动作，`NSWindow.sendEvent` 重放精确手势，`overlap-check` 采样实际窗口矩形。不得用其中一层代替全部层，也不得把工具连接成功写成行为通过。

## 2026-07-28 · 只调距离阈值无法同时解决拖拽与抚摸

**现象**：旧阈值下，真人按住小幅移动只在抬起时得到一次单击爱心，无法进入连续抚摸。把小幅移动阈值降到 6 点后，抚摸立刻变灵敏，但每次快速拎动都会先经过该距离并触发爱心。

**根因**：拖拽和抚摸共享同一个 `mouseDown` 起点。只比较累计路径与净位移时，快速拖拽的前几帧与小幅抚摸完全相同，距离规则无法在那一刻知道用户后续意图。

**结论**：采用短时间与折返共同仲裁。24 点净位移无论快慢都锁定拖拽；只有按住 0.18 秒后仍在起点 20 点内、累计移动至少 6 点并出现至少 4 点折返，才锁定抚摸。手势锁定后本次按下不再切换，见 ADR-024。

## 2026-07-28 · 收纳零重叠不代表自由活动不会叠成一团

**现象**：隐藏全过程的模型与 WindowServer 采样都无相交，但九只自由活动一段时间后仍会出现身体大面积重叠。

**根因**：ADR-023 只约束收纳过渡和边缘槽位。普通行为各自根据屏幕边界移动，世界没有宠物之间的接触边界。

**结论**：自由活动使用比完整画布更小的身体核心碰撞，禁止核心长期相交，同时允许耳朵、尾巴、四肢和社交动作部分重叠。不要复用收纳的完整窗口互斥，否则贴贴与打闹会被一并消灭，见 ADR-025。
