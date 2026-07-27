# ARCHITECTURE · petsdesk

> 决策理由在 `DECISIONS.md`，这里只放结论与结构。宠物包格式在 `SPEC.md`。

## 分层

```
┌─────────────────────────────────────────────┐
│  素材管线（构建期，在 Codex 侧跑，不进 app） │
│  参考照 → canonical 三视图 → 帧派生 → 宠物包 │
└───────────────────┬─────────────────────────┘
                    │  宠物包（帧图 + pet.json）= 唯一交接契约
┌───────────────────▼─────────────────────────┐
│  app（Swift / AppKit，macOS，零网络）        │
│                                             │
│  OverlayWindow   单个全屏 nonactivating panel│
│    └ PetStage    所有宠物共处的渲染上下文    │
│        ├ PetActor × N   单只：状态机 + 图层  │
│        ├ Director       出勤轮换 + 关系互动  │
│        └ HitTester      按 alpha 掩码判命中  │
│  TrayMenu        点名 / 全员 / 逗猫模式 / 退出│
│  PetLoader       读 pets/ 目录，热加载       │
└─────────────────────────────────────────────┘
```

## 关键选型（理由见 DECISIONS）

| 项 | 选择 | 否决项 |
|---|---|---|
| 平台层 | **Swift + AppKit + Core Animation** | Tauri / Electron（常驻功耗 + nonactivating 在 macOS 上难做干净），SpriteKit（常驻场景功耗偏高，对纯 2D 精灵过重） |
| 窗口拓扑 | **单个全屏透明窗口装全部宠物** | 一只一个小窗口（宠物之间看不见彼此、无法互相遮挡，杀掉互动这个核心乐趣） |
| 动画 | **少帧 + 分层程序化二次动画** | 全逐帧（9 只 × 7 状态 × 6 帧 = 378 帧，gpt-image-2 一致性撑不住） |
| 素材耦合 | **包格式解耦，渲染器只认包** | 素材编译进 app（9 只无法增量交付，加第 10 只要改代码） |

## 部署目标
**最低 macOS 14.0**（`NSView.displayLink` 的下限），**实际开发与验收在 macOS 26**（Maxwell-MBP 当前 26.5.2）。

## 核心机制

### 一、窗口：全屏 nonactivating panel
- `NSPanel`，`styleMask` 含 `.nonactivatingPanel` + `.borderless`，`isFloatingPanel = true`
- `level` 取桌面图标之上、普通窗口之下或之上（v1 定在普通窗口之上，浮在最前；可配）
- `collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]`
- `isOpaque = false`，`backgroundColor = .clear`，`hasShadow = false`
- 不进 Dock / Cmd-Tab：app 以 accessory 形态运行（`LSUIElement` / `NSApp.setActivationPolicy(.accessory)`）

### 二、点击穿透：窗口 alpha 决定穿透，hitTest 决定命中谁

这是两件不同的事，**别搞混，混了会把排查方向带偏一整天**：

- **跨进程穿透由 WindowServer 负责，发生在事件投递进本进程之前。** 依据是窗口 backing store 的逐像素 alpha：透明区域的点击直接落到下层的别的 app，根本不会进入 petsdesk。前提就是上面那节的 `isOpaque = false` + `backgroundColor = .clear`。
- **`hitTest(_:)` 只在事件已经进来之后起作用**，用途是判定命中的是哪只宠物、是否命中它当前帧的不透明像素（两只宠物包围盒重叠时不可省，对应 SPEC 的 `hitbox: "alpha"`）。
- **`hitTest` 返回 `nil` 不会让事件穿透**，只会让本窗口把它吞掉。AppKit 没有任何 API 能把已投递到本进程的鼠标事件转交给别的 app。

> **兜底**：`ignoresMouseEvents` 可以留作兼容开关，用**事件驱动**方式切换（`NSTrackingArea` / `NSEvent` monitor）。
> 别用定时轮询鼠标位置那套写法：快速移动会丢事件，而且持续轮询会毁掉 idle 功耗。

### 三、宠物：状态机 + 图层
每只 `PetActor` 持有：
- **行为状态机**：`idle / walk / sit / sleep / groom / happy / startled / held / falling` 等，转移权重由 `pet.json` 的 `personality` 调制
- **图层组**：身体是少量帧，尾巴 / 耳朵 / 眼睛是独立图层，由代码驱动摆动、眨眼、呼吸缩放、挤压拉伸（squash & stretch）
- **脚底锚点**：贴地和落地物理用它，不用图片中心

### 四、Director：出勤与互动
- **出勤**：维护在场名单（默认 2~3 只），按性格作息随机换班；支持钉选、点名、全员出场
- **互动**：每 tick 检查在场宠物两两距离，按 `relations.json` 的关系触发互动（贴贴 / 追赶 / 躲避 / 怕）
- **稀有事件**：低频随机 + 日期触发（生日 / 节日），复用现有帧 + 脚本编排

### 五、功耗（硬性验收项，不是优化项）
- 渲染循环用 `NSView.displayLink(target:selector:)`（macOS 14+，返回 `CADisplayLink`），不用 `Timer` 死循环
- ⛔ **`CVDisplayLink` 整族已于 macOS 15.0 弃用，本项目禁用**。Apple 给的替代就是上面那个。它的 callback 还跑在非主线程，与 CALayer 渲染不匹配。见 ADR-011
- idle 降帧用 `CADisplayLink.preferredFrameRateRange` 表达（idle 8~12 fps，全体 idle 且无交互时降到 2~4 fps），不要自己数帧丢帧
- 窗口不可见时**停止渲染循环**，不只是隐藏。分两种情形，**第二种是自动挂起覆盖不到的**：
  - 窗口隐藏 / 不在任何显示器上 → displayLink 自动不回调，无需额外代码
  - ⚠️ 被**全屏应用 / 屏幕共享遮挡**不属于上述情形。本窗口是 `.canJoinAllSpaces + .fullScreenAuxiliary`，遮挡时 displayLink 照常回调，必须显式判 `NSWindow.occlusionState` 不含 `.visible` 时把 `displayLink.isPaused = true`
  - 锁屏走 `DistributedNotificationCenter` 的 `com.apple.screenIsLocked` / `com.apple.screenIsUnlocked`（`NSWorkspace` 没有锁屏通知）
- 验收：`sudo powermetrics --samplers tasks --show-process-energy`（**必须 root**，否则直接报 `powermetrics must be invoked as the superuser`），idle CPU 与 Energy Impact 数字写进 CHANGELOG

## 几个反直觉的点（这节能省你很多时间）

1. **不要给 contentView 或它的 layer 铺覆盖全屏的非透明填充**。调试底色、逗猫模式蒙层、渐晕、`shouldRasterize` 产生的整屏 surface 都算。一旦全屏出现非零 alpha，WindowServer 立刻开始吞掉整屏点击，症状是「整块屏幕点不动」，而且**查 `hitTest` 永远查不出来**。需要蒙层就只在宠物周围局部铺，或另开一个小窗口。
2. **`CVDisplayLink` 已于 macOS 15.0 弃用**，替代是 `NSView.displayLink(target:selector:)`。见「五、功耗」与 ADR-011。
3. **`NSView.displayLink` 的自动挂起覆盖不到「被全屏应用或屏幕共享遮挡」**。本窗口是 `.canJoinAllSpaces + .fullScreenAuxiliary`，遮挡时它照常回调，要自己判 `occlusionState`。
4. **单窗口拓扑是刻意的**。改成一只一窗口，宠物之间就看不见彼此、无法互相遮挡，互动这个核心乐趣直接没了（ADR-002）。
5. **渲染器不该认识任何一只具体宠物**。app 里出现某只猫的名字或花色分支，就意味着加第 10 只要改代码（ADR-004）。想让某只特别一点，走 `pet.json` 的参数。
