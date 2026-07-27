# DECISIONS · petsdesk（append-only）

> 每条 = Problem / Constraint / Decision / Alternatives（否决）/ Tradeoff。
> ADR-001..013 均为 2026-07-27 立项当天产出，实现开始前定。
> 其中 **ADR-011 / 012 来自立项后的多 agent 对抗验证**（4 视角找问题 + 逐条反驳，8 条指控确认 4 条），修的是立项稿里的事实性错误。
> **ADR-013 是 Maxwell 当天推翻立项稿的一次拍板**（开源公开 + 拆掉红线体系）。

---

## ADR-001 · 纯陪伴桌宠，不接任何 agent 状态
**日期**：2026-07-27
**Problem**：起念来自 OpenAI Codex Pets（2026-05 发布，桌面悬浮层显示 agent 的 running / waiting / review / failed 状态）。要不要照抄那条「agent 状态可视化」的路。
**Constraint**：Maxwell 的真实诉求是「让家里那九只活在桌面上，可以挑逗」，与 agent 状态无关。
**Decision**：明确砍掉所有状态承载能力。它是宠物，不是仪表盘。
**Alternatives**：① 给 Claude Code 做同款状态桌宠（否决：不是想要的东西）② 做通用 agent 状态桌宠协议层（否决：同上，且是另一个项目）。
**Tradeoff**：放弃了「顺手解决 agent 黑箱问题」的复用价值，换来范围极度干净。这两件事以后要做也应该是两个项目。

---

## ADR-002 · 单个全屏透明窗口装全部宠物，不是一只一窗口
**日期**：2026-07-27
**Problem**：9 只宠物在桌面上，用一只一个小窗口还是一个全屏窗口承载全部。
**Constraint**：7 猫 2 狗最大的乐趣是**它们之间的互动**（追逐、贴贴、抢地盘、狗一来猫散开）。
**Decision**：单个全屏 nonactivating panel，所有宠物在同一渲染上下文里。
**Alternatives**：一只一窗口（否决：宠物之间彼此不可见、无法互相遮挡、无法共享空间坐标系，直接杀掉互动这个核心乐趣；且 9 个 panel 的生命周期管理并不更简单）。
**Tradeoff**：包围盒重叠时要自己按 alpha 掩码判命中（一只一窗口时窗口边界天然就是命中边界）。这个成本可控，换来的互动能力不可替代。
**订正（2026-07-27，对抗验证）**：原文写的是「点击穿透要自己按 alpha 掩码做 hitTest」，**这是错的**。跨进程穿透由 WindowServer 按窗口 backing store 的逐像素 alpha 决定，发生在事件投递进本进程之前，`hitTest` 管不着。`hitTest` 的真实职责只是「事件进来后判定命中哪只宠物」。机制详述见 ARCHITECTURE「二、点击穿透」。

---

## ADR-003 · macOS 原生 Swift / AppKit，不用 Tauri 或 Electron
**日期**：2026-07-27
**Problem**：Maxwell 手上已有多个 Tauri 项目（juancai-crm / jobs-hunt / student-kpscan），复用栈是最省的路。
**Constraint**：这是一个**常驻**进程，功耗和「绝不抢焦点」是产品红线（见 CORE）。
**Decision**：Swift + AppKit + Core Animation，仅 macOS。
**Alternatives**：① Tauri（否决：nonactivating panel + 全屏透明 + 逐像素穿透在 macOS 上要大量 objc 绕行，webview 常驻功耗也高于原生图层）② Electron（否决：同上且更重）③ SpriteKit（否决：常驻场景对纯 2D 精灵过重，功耗不划算，改用 CALayer）。
**Tradeoff**：放弃跨平台（Non-Goal 已明确不要）与已有 Tauri 经验的复用。Codex 写 Swift 无障碍，这个代价可接受。

---

## ADR-004 · 素材与代码解耦，定义宠物包格式
**日期**：2026-07-27
**Problem**：素材生成（gpt-image-2，在 Codex 侧）和渲染器实现是两条不同节奏的工作，且要交付 9 只。
**Constraint**：9 只必须能**增量交付**，加第 10 只不应该改代码。
**Decision**：定义宠物包格式（帧图 + `pet.json`，见 SPEC），渲染器只认包，绝不硬编码任何一只宠物。
**Alternatives**：素材直接编译进 app（否决：9 只无法增量、加宠物要改代码、素材侧和代码侧无法并行）。
**Tradeoff**：多一层格式设计与校验成本。收益是渲染器可以用占位素材（纯色方块）先行开发，与试片并行。

---

## ADR-005 · 画风由试片决定，且必须在真实显示尺寸下评审
**日期**：2026-07-27
**Problem**：像素风 / Q 版扁平描边 / 拟真毛绒，选哪个。用户明确表示不清楚哪个效果好。
**Constraint**：桌宠在屏上实际高度约 120pt。gpt-image-2 出的 1024px 图在预览里张张好看，缩到 120pt 后拟真毛绒会糊成色块，而粗描边和像素风反而立得住。
**Decision**：不在纸上定。出 3 风格试片，**按 120pt 摆在真实壁纸上评审**，四条判据按序：① 缩小后能否认出是哪只（不过直接淘汰）② 同一只连生 5 张漂不漂 ③ 9 只不同花色放一起风格是否统一 ④ 想不想伸手撸。
**Alternatives**：按经验直接定粗描边 Q 版（否决：这是先验不是证据，且用户的审美偏好无法被我代替）。
**Tradeoff**：多花一轮试片时间。相对于选错风格后 9 只全部返工，这一轮极其便宜。
**注**：先验押注是粗描边 Q 版扁平赢、像素风次之、拟真毛绒死在判据 ① 和 ②。出片为准。

---

## ADR-006 · 分层 + 程序化二次动画优先于逐帧
**日期**：2026-07-27
**Problem**：最小状态集 7 个（idle / walk / sit / sleep / happy / startled / held），每状态 6 帧 = 42 帧/只，9 只共 378 帧。
**Constraint**：gpt-image-2 逐帧生成 378 张且保持「还是同一只猫」不现实，一定会漂。
**Decision**：身体用极少帧（idle 甚至 1~2 张），尾巴 / 耳朵 / 眼睛拆独立图层，由代码驱动摆动、眨眼、呼吸缩放、挤压拉伸。
**Alternatives**：① 全逐帧（否决：一致性撑不住，见上）② 骨骼动画 / Live2D 式变形（否决：素材制作成本从「生图」升级为「绑定」，超出 gpt-image-2 管线能力）。
**Tradeoff**：动画表现力上限低于精心逐帧。但在「一致性」和「可产出」面前，这是唯一能跑通 9 只的路。

---

## ADR-007 · canonical 三视图先行，后续帧一律 image-to-image 派生
**日期**：2026-07-27
**Problem**：如何控制同一只宠物跨帧的形象一致性。
**Constraint**：每次从 prompt 重新生成必然漂移。
**Decision**：每只先定死一套标准三视图立绘（正 / 侧 / 背），**之后所有帧都以它为参考做 image-to-image 派生，绝不从 prompt 重生**。三视图是这只宠物的真相源。
**Alternatives**：靠详尽的 prompt 描述保持一致（否决：实测不可靠，花色位置这类细节无法用文字锁死）。
**Tradeoff**：三视图定稿这一步会反复，但它是唯一一次值得反复的地方。

---

## ADR-008 · 性格表 + 关系矩阵作为一等数据
**日期**：2026-07-27
**Problem**：怎么让桌面上跑的是「Maxwell 家那九只」，而不是九只随机猫。
**Constraint**：画风只负责第一眼；持续的「像不像」来自行为。
**Decision**：把每只的真实性格（活泼度 / 粘人度 / 睡眠 / 胆量 / 常驻位置 / 招牌动作）和 9×9 真实社交关系（贴贴 / 追 / 躲 / 怕）编码成 JSON，作为一等输入数据，调制行为状态机与互动触发。
**Alternatives**：所有宠物共用一套行为参数，靠外形区分（否决：一眼之后就穿帮，且浪费了「这是真实的九只」这个唯一护城河）。
**Tradeoff**：需要 Maxwell 认真填两张表。成本几乎为零，收益是整个产品的灵魂。**填表时按真实情况写，不美化。**

---

## ADR-009 · 默认「背景生物」，一切响应需显式意图
**日期**：2026-07-27
**Problem**：桌宠随时响应鼠标会持续打断工作。
**Constraint**：这是一个常驻在工作桌面上的东西，干扰性是它的头号死因。
**Decision**：默认鼠标划过不触发任何反应，事件直接穿透；只有显式意图（悬停超阈值 / 点击 / 拖拽 / 主动进入逗猫模式）才响应。全屏应用、屏幕共享、演示、锁屏时自动隐藏且停止渲染。逗猫棒是显式进出的模式，绝不默认跟随鼠标。
**Alternatives**：默认响应悬停（否决：正常用鼠标时会全程在撸猫，几天内必被关掉）。
**Tradeoff**：牺牲了一部分「主动卖萌」的机会。用低频稀有事件补，见 PRD。

---

## ADR-010 · v1 硬性只做 1 只，跑通全链路才铺量
**日期**：2026-07-27
**Problem**：9 只是一起做还是逐只做。
**Constraint**：管线（生图 → 包 → 渲染 → 缩到 120pt 还像它本猫）任何一环没跑通，9 只齐上就是 9 倍返工。
**Decision**：v1 只做 1 只，挑花色辨识度最高的（三花 / 玳瑁 / 奶牛优先，纯色猫最难先不碰），把生图到桌面上会动这条链跑穿再铺量。
**Alternatives**：9 只并行生成节省时间（否决：把风险从线性放大到 9 倍，且第一只必然要返工数轮）。
**Tradeoff**：v1 交付时桌面上只有一只，观感单薄。这是正确的代价。

---

## ADR-011 · 渲染循环用 `NSView.displayLink`，禁用已弃用的 `CVDisplayLink`
**日期**：2026-07-27（立项后对抗验证追加）
**Problem**：立项稿的 ARCHITECTURE 写「用 `CADisplayLink` 或 `CVDisplayLink` 驱动」，HANDOFF 与 AGENTS 进一步把实现指定成 `CVDisplayLink`。
**Constraint**：目标系统 macOS 26（最低 14.0）。`CVDisplayLink` 整族已于 **macOS 15.0 弃用**，Apple 给的替代明确写着 `NSView.displayLink(target:selector:)` / `NSWindow.displayLink` / `NSScreen.displayLink`。照原文写等于一上来就用弃用 API，必然返工重写渲染循环；并列成「或」也让接手方无从取舍。
**Decision**：统一用 `NSView.displayLink(target:selector:)`（macOS 14+，返回 `CADisplayLink`）。idle 降帧用 `preferredFrameRateRange` 表达，不自己数帧丢帧。
**Alternatives**：`CVDisplayLink`（否决两条：① macOS 15 起已弃用 ② callback 跑在非主线程，与 ADR-003 选定的 CALayer 渲染不匹配）；`Timer` 循环（否决：破坏 idle 零功耗红线）。
**Tradeoff**：把最低系统抬到 macOS 14.0。本项目只服务 Maxwell 的两台 Mac（均 macOS 26），无成本。
**附带收益**：`NSView.displayLink` 在 view / window 不在任何显示器上时**自动挂起**，省掉一整套可见性检测。**但它覆盖不到「被全屏应用或屏幕共享遮挡」**，那种情形本窗口（`.canJoinAllSpaces + .fullScreenAuxiliary`）照常回调，必须显式判 `NSWindow.occlusionState`。锁屏走 `DistributedNotificationCenter` 的 `com.apple.screenIsLocked`，`NSWorkspace` 没有这个通知。

---

## ADR-012 · 素材侧 alpha 来源必须显式定死（`gpt-image-2` 不支持透明背景）
**日期**：2026-07-27（立项后对抗验证追加）
**Problem**：立项稿假定素材全程走 `gpt-image-2`，并在 SPEC 与三风格 prompt 里一律要求「透明背景 / PNG 带 alpha」。
**Constraint**：核实后两处事实错误。① 模型 ID 是 `gpt-image-2`（带连字符），原文的 `gpt-image2` 传进 API 会被拒。② **`gpt-image-2` 不支持透明背景**：其 `background` 参数 enum 只剩 `auto` / `opaque`，`transparent` 已从参数空间移除，请求会报错或吐出「把棋盘格烤进像素」的假透明。仍原生支持透明的是 `gpt-image-1.5`。
这不是美观问题：SPEC 的 `hitbox: "alpha"` 与 ARCHITECTURE 的穿透机制**全部硬依赖真 alpha 通道**，拿到假透明后整只宠物会变成一个不透明矩形，穿透红线直接破功。
**Decision**：
① 全仓模型名改 `gpt-image-2`。
② **v0 试片用 `gpt-image-1.5` + `background="transparent"` 出真 alpha，不走抠图**。理由：三个风格必须在同等 alpha 质量下比较，抠图对毛绒边缘的伤害远大于像素风，会污染 ADR-005 的判据 ①，让风格选型结论失真。
③ **量产模型此刻不定死，作为试片的产出之一**。选定风格后实测两条路哪条的 120pt 成片更能过判据 ①②，再写进 SPEC：方案 A 全程 `gpt-image-1.5`（省一道工序，但 image-to-image 派生的一致性弱于 `gpt-image-2`，而一致性是 PRD 自述最承重的假设）；方案 B `gpt-image-2` 出不透明图 + 强制串一道抠图（BiRefNet / RemBG 一类）。
④ SPEC 里 alpha 来源必须逐包注明；走抠图路线的追加边缘验收（无白边、羽化 ≤2px、深浅两种壁纸各验一遍）。
**Alternatives**：直接在 prompt 里写「透明背景」指望模型照做（否决：官方明示不支持，得到的是实心底或假透明棋盘格，且这种失败**在浅色壁纸上看不出来**，会一路带到 v1 才爆）。
**Tradeoff**：v0 与量产可能用不同模型，多一层认知负担。相对于「穿透红线在 v1 才发现破功」，这是必须付的。
**不改 ADR-004 / 005 / 006**：这三条的成本判断分别建立在解耦、显示尺寸、逐帧一致性上，与透明无关，改它们属于误伤。真正被本条回指订正的是 ADR-002 的 Tradeoff。

---

## ADR-013 · 开源公开，拆掉红线体系
**日期**：2026-07-27（Maxwell 拍板，推翻立项稿）
**Problem**：立项稿按「私人项目」写：本地私有仓不 push、原始照片 gitignore、CORE 六条「绝不」+ ARCHITECTURE 七条禁改项，且这套红线在 CORE / CLAUDE.md / AGENTS.md / HANDOFF / CONVENTIONS 五个文件里重复了五遍。
**Constraint**：Maxwell 的原话是「太复杂了，尤其是关于红线。先不要做任何限制，宠物名称、图片、头像都可以进 GitHub 公开仓库」。这是个自娱项目，不是合规工程。
**Decision**：
① 开源到 GitHub 公开仓，宠物名字 / 参考照片 / 立绘 / 性格与关系数据全部入 git。`.gitignore` 只留构建产物。
② 拆掉「绝不」和「禁改项」这两套框架。CORE 只保留两条**设计前提**（不抢焦点、idle 不掉电），ARCHITECTURE 的禁改项改写成「几个反直觉的点」，措辞从禁令改成会省时间的事实。
③ 消除跨文件的红线复述，每条只在一处展开，其余指过去。
**Alternatives**：保留红线只做措辞软化（否决：问题不在措辞，在于同一套约束被重复五遍，读起来像合规文档而不是一个养猫项目）。
**Tradeoff**：约束变软之后，Codex 更可能在实现里踩掉「不抢焦点」或「idle 功耗」。这两条因此从 CORE 的红线降级为设计前提，并**保留在 ROADMAP 的 v1 验收清单里**，靠验收而不是靠禁令兜住。
**保留不动**：Non-Goals（不接 agent 状态 / 不做养成 / 只做 macOS / 运行时不联网）。那是产品定义，不是限制。
