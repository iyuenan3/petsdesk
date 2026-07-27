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
| 动画 | **少帧 + 分层程序化二次动画** | 全逐帧（9 只 × 7 状态 × 6 帧 = 378 帧，gpt-image2 一致性撑不住） |
| 素材耦合 | **包格式解耦，渲染器只认包** | 素材编译进 app（9 只无法增量交付，加第 10 只要改代码） |

## 核心机制

### 一、窗口：全屏 nonactivating panel
- `NSPanel`，`styleMask` 含 `.nonactivatingPanel` + `.borderless`，`isFloatingPanel = true`
- `level` 取桌面图标之上、普通窗口之下或之上（v1 定在普通窗口之上，浮在最前；可配）
- `collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]`
- `isOpaque = false`，`backgroundColor = .clear`，`hasShadow = false`
- 不进 Dock / Cmd-Tab：app 以 accessory 形态运行（`LSUIElement` / `NSApp.setActivationPolicy(.accessory)`）

### 二、点击穿透：alpha 掩码 hitTest
窗口铺满全屏但绝大部分是空的，必须让事件穿到下层的真实窗口。做法是在 contentView 重写 `hitTest(_:)`：命中某只宠物当前帧的**不透明像素**才返回该视图，否则返回 `nil` 让事件穿透。

> **禁改**：不要用「全局 `ignoresMouseEvents = true` + 定时轮询鼠标位置来回切换」的写法。那套在快速移动时会丢事件、且持续轮询破坏 idle 零功耗红线。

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
- idle 降帧到 8~12 fps；全体 idle 且无鼠标交互时进一步降到 2~4 fps
- 窗口不可见（全屏应用 / 锁屏 / 屏幕共享）时**停止渲染循环**，不只是隐藏
- 用 `CADisplayLink` 或 `CVDisplayLink` 驱动，不用 `Timer` 死循环
- 验收：`powermetrics` 实测 idle 时 CPU 占用与 Energy Impact，写进 CHANGELOG

## 禁改项（改了要先回写 DECISIONS）
1. **单窗口拓扑**。改成一只一窗口就杀掉了宠物互动。
2. **渲染器不认识具体宠物**。app 里绝不能出现任何一只猫的名字、花色、专属逻辑，一切从 `pets/` 读。
3. **零网络**。app 不得引入任何发起出站连接的代码路径。
4. **nonactivating**。任何让窗口能被激活、进 Dock 或 Cmd-Tab 的改动都是红线。
5. **原始照片不进 git**。
