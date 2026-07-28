# CHANGELOG · petsdesk（倒序）

> 版本块 = 版本 + 日期 + Added / Changed / Fixed / Removed / Deprecated。理由链 DECISIONS。

## v0.1.5 · 2026-07-28 · 平台稳定性与自然接触

### Added
- 交互探针增加底层滚轮计数与累计方向；事件驱动器增加内屏拓扑、当前窗口 owner 和跨 Space 窗口检查
- 事件驱动器增加自由活动身体核心深度重叠采样，与收纳完整窗口零相交检查分开
- 显示器新增、移除、尺寸变化与断开屏幕道具清理的模型测试
- `PETSDESK_TEST_ACTIVITY`、`PETSDESK_TEST_START_HIDDEN`、`PETSDESK_DEBUG_PERFORMANCE` 和 Space 生命周期诊断
- 自由活动身体核心碰撞：普通动作保持个人空间，贴贴和打闹允许更近的部分重叠

### Changed
- 拖拽与抚摸改为 0.18 秒时间仲裁：快速越过 24 点直接拎动，延时后在身体附近小幅移动才进入抚摸
- 未变化的宠物外观、道具与窗口矩形跳过重复重绘和 `setFrame`

### Fixed
- 修复小幅移动只能在抬起时得到单击反馈，无法连续抚摸
- 修复快速拎动必然先触发一次爱心
- 修复九只自由活动时身体核心可以长期大面积重叠
- 修复逐只把多只宠物拎到同一侧边位置时身体核心大面积重叠
- 收紧批量与手动边缘收纳间距：允许头部和肢体贴贴，不再把宠物分散得像独立槽位
- 修复显示器缩小时多个隐藏宠物被一起截断到同一坐标

### Verification
- 底层探针连续收到 650 次滚轮事件，文本框持续为 first responder
- 从探针 Space 切到另一个工作 Space 后，九只仍可见并能接收真实鼠标，原工作 app 保持 frontmost
- 最终候选的真实 AppKit 窗口自检记录到单击 1 次回应、往返抚摸 4 次连续回应，以及完全没有抚摸事件的直线拖拽链
- WindowServer 连续 30 秒完成 1135 次自由活动采样，始终观察到 9 个窗口且身体核心深度重叠为零
- 占位角色资源基线：用户活跃约 4.1% CPU / 21 MB，闲置自由活动约 5.5% / 20 至 21 MB，全员隐藏约 0.35% / 18 MB
- `top` 相对 `POWER` 短采样约为 3.5、5.9 和隐藏中位数 0.1；该列不是瓦特值
- 55 项 Swift 测试与 Release 构建通过；Maxwell 已确认最终手势、自由活动局部重叠和边缘贴贴观感通过

### Still pending
- 当前没有外接显示器，热插拔只完成模型测试，未做实机验收
- 正式宠物素材、真实家庭包、正式动画 GPU 与电量，以及一个真实工作日的注意力测试

## v0.1.4 · 2026-07-28 · 目标机基础交互验收

### Added
- 为 `PetsDeskInteractionProbe` 临时组装本地 `.app` 验收包，使 Computer Use 可以按 bundle id 读取窗口状态并执行直接点击；该包位于忽略提交的 `.build/`，不进入产品或仓库
- 目标机验收证据回写到 ARCHITECTURE、DECISIONS、ROADMAP、MEMORY、README 和交接文档

### Verification
- Computer Use 读取到探针按钮、焦点文本框与状态标签，并直接把底层按钮计数从 13 增加到 14
- Maxwell 使用真实鼠标完成探针验收，确认宠物覆盖处由宠物优先接收点击，移开后底层按钮恢复，点击或拖动宠物后文本仍输入原工作窗口
- 真实 petsdesk 窗口日志记录到宠物单击回应、开始拖拽、连续拖动与结束拖拽
- 进程内 `NSWindow.sendEvent` 复验记录到单击 1 次回应、一次按住往返 5 次连续抚摸反馈，以及完整拖拽链
- WindowServer 解锁后再连续采样 582 次，每次均观察到 9 个宠物小窗口，隐藏全过程零相交
- 41 项 Swift 测试、Release 构建与格式检查通过

### Still pending
- 跨 app 滚轮穿透、不同 Space、显示器热插拔和功耗
- 正式宠物素材、真实家庭包和 PNG 动画渲染

## v0.1.3 · 2026-07-28 · 隐藏全过程防重叠

### Added
- `PetRoutePlanner`：按目标槽位占用关系安排出发顺序，并在完整宠物窗口之间规划绕行路径
- 两项逐帧隐藏测试，覆盖 1000 × 700 测试空间与目标机 2056 × 1329 分辨率、60Hz 推进
- `PetsDeskEventDriver overlap-check`：直接从 WindowServer 连续采样实际宠物窗口并报告首次相交
- 锁屏下可运行的确定性自动隐藏时钟，只在 `PETSDESK_SELF_TEST_HIDE=1` 验收模式启用

### Fixed
- 修复直线隐藏轨迹在途中穿过其他宠物，以及后出发宠物挡住先到达槽位的问题
- 修复多段路径在拐点丢失本帧剩余路程，导致实际完成时间晚于下一只出发时间
- 修复 macOS 自动约束 titled panel 到可见区域，导致底部偷看宠物被抬高并撞上左下角宠物

### Verification
- 41 项 Swift 测试通过，Release 构建与格式检查通过
- 目标 MacBook 上连续 15 秒采样 515 次，每次均观察到 9 个宠物小窗口，隐藏全过程零重叠
- 最终底部窗口位于 WindowServer y=1302/1304，左右边缘与 Dock 两侧的完整窗口边界互不相交

### Pending manual check
- Computer Use 仍因 Mac 锁定而不能发送真实鼠标事件；点击、拖动、抚摸、跨 app 穿透和不抢焦点待解锁后完成

## v0.1.2 · 2026-07-28 · 可重复桌面交互验收

### Added
- `tools/PetsDeskInteractionProbe.swift`：受控底层窗口，实时显示按钮点击计数、文本输入焦点、active app 和 key window 状态
- `tools/README.md`：Computer Use 真实鼠标验收顺序和两个诊断工具的构建方法
- `PetsDeskEventDriver windows [owner-name]`：可以检查 petsdesk 之外的验收窗口边界

### Verification
- 交互探针已通过独立 Swift 编译与格式检查
- 目标机已成功创建 720 × 472 点的探针窗口，Core Graphics 可以读取其边界
- 39 项核心测试再次通过

### Pending manual check
- Computer Use 第二次连接仍明确报告 Mac 已锁定；真实鼠标验收仍需用户解锁并完成首次系统授权

## v0.1.1 · 2026-07-28 · 桌面交互与群体收纳修复

### Added
- `PointerGestureClassifier`：单击触发一次轻回应，直线移动进入拖拽，按住往返移动连续触发抚摸
- 4 项手势分类测试和 1 项边缘完整窗口不重叠测试，自动化测试总数达到 39
- 进程内 AppKit 输入自检与 `tools/PetsDeskEventDriver.swift` 目标机诊断工具

### Changed
- 窗口拓扑改为每显示器一个永久穿透的被动舞台，加每宠物一个紧贴画布的小型 nonactivating 交互窗口，所有窗口继续共享同一个模拟世界
- “隐藏全部”按宠物当前位置选择最近方向，左、右和 Dock 两侧按完整宠物尺寸分配槽位
- “全部放出”和“隐藏全部”均保留逐只跑动过渡；放出目标使用九个独立位置
- 全屏视频保护根据最新反馈移到 Next，不进入当前 MVP

### Fixed
- 修复鼠标命中日志能识别宠物但 `mouseDown`、拖动和抚摸没有进入 responder 链的问题
- 修复全部放出后九只重叠
- 修复全部隐藏后同侧宠物窗口互相重叠
- 修复单击没有可见轻回应，及抚摸手势无法与直线拖拽区分

### Verification
- 39 项 Swift 测试通过
- 进程内窗口事件自检确认单击、连续抚摸、开始拖拽、拖动和结束拖拽均到达业务层
- Core Graphics 检查确认桌面上是 9 个约 104 至 118 点的宠物小窗口，加 1 个永久穿透的显示器舞台
- 自动隐藏完成后，左侧 3 个、右侧 3 个、Dock 左右两侧 3 个窗口的完整边界互不相交

### Pending manual check
- Computer Use 已连接，但首次系统权限未在锁屏前完成；最终真实鼠标点击、拖动、抚摸、跨 app 穿透和不抢焦点仍需用户解锁后补跑

## v0.1.0 · 2026-07-28 · 技术底座原型

### Added
- SwiftPM 工程：`PetsDeskCore`、`PetsDeskApp`、`PetsDeskValidate` 和 XCTest
- 家庭包模型、严格与恢复式加载器、PNG alpha 与尺寸校验、路径安全和命令行校验器
- 猫狗物种模板、个体性格、能力过滤、偏好、定向关系和本地覆盖合并
- 自由模式闲置策略、专注会话、约 40 分钟首次提醒和约 20 分钟递增提醒
- 7 只占位猫与 2 只占位狗的共享模拟世界
- 每显示器 AppKit 透明舞台、直接拖拽、边缘偷看、全员收纳和全员放出
- 激光笔、逗猫棒、飞盘和零食的统一道具接口与占位交互
- 锁屏和系统睡眠暂停，解锁与唤醒后恢复原会话
- 31 项自动化测试

### Changed
- 生命周期从 pre-code 进入技术原型
- ADR-011 的单个 view display link 细化为单个 `NSScreen.displayLink` 推进共享世界，见 ADR-019
- 本地行为覆盖落点定为 `Application Support/petsdesk/overrides.json`
- 单宠文件损坏可隔离跳过，家庭级清单、关系文件和不安全路径仍拒绝整包

### Known gaps
- 正式 PNG 动画渲染与逐帧 alpha 命中尚未接入
- 跨应用点击穿透、不抢焦点、Space、全屏媒体和显示器热插拔需要目标机人工验收
- 功耗尚未运行 `powermetrics`，不能宣称达标
- 正式九宠素材、真实档案与关系尚未创建

## v0.0.1 · 2026-07-28 · 产品基线重建

### Added
- 完整 PRD：记录远距离家庭陪伴的真实动机、自由与专注模式、渐进提醒、边缘收纳、道具、多显示器和家庭包需求
- ADR-014..018：九宠 MVP、直接交互、家庭包与行为模型、每显示器舞台、后置 LLM / 音效 / 屏保 / Watch
- 家庭包 v1 draft：`household.json` + `pet.json` + `behavior.json` + 定向 `relations.json`
- 朋友家庭包的本地导入边界：朋友自行提供合规素材，app 不负责原始照片生成
- GitHub 公开仓库 `iyuenan3/petsdesk`，默认分支 `main`
- 面向开源访问者的项目 README

### Changed
- 项目中文名由「桌上九只」改为「桌面宠物」
- 产品成功从“单宠 120pt 试片与连续生图稳定”改为“九只可辨认、行为像本宠、可陪伴且可控收纳”
- 单宠与双宠降为内部原型，MVP 改为完整 7 猫 2 狗
- 输入规则改为宠物可见像素优先接收点击，透明区域穿透
- 窗口拓扑从全局单窗口改为每显示器一个舞台窗口，共享模拟世界
- 多显示器、全屏媒体保护和专注提醒进入 MVP
- 性格从单层数值扩展为物种模板、个体性格、偏好、素材能力、短期记忆与定向关系
- 素材规范不再锁死固定显示高度或特定生成模型

### Removed
- MVP 的音效、自定义屏保、Apple Watch、LLM 场景导演和窗口化视频语义
- “默认鼠标穿过宠物身体”“默认只出勤 2 至 3 只”“产品 v1 只做一只”等旧产品结论

## v0.0.0 · 2026-07-27 · 立项

### Added
- 项目骨架：`AIREADME/` 12 文件 + `CLAUDE.md`（router）+ `AGENTS.md`（Codex 入口）+ `README.md` + `HANDOFF-CODEX.md`（交接作业书）+ git init
- ADR-001..010：定位（纯陪伴不接 agent 状态）/ 单窗口拓扑 / Swift 原生 / 素材解耦 / 画风试片法 / 分层动画 / canonical 三视图 / 性格与关系表 / 背景生物红线 / v1 只做一只
- `SPEC.md` 宠物包格式 v0（draft）：`pet.json` + `relations.json` + 目录布局 + 图像规范

### Changed（立项当天对抗验证后修，4 视角 8 条指控确认 4 条）
- **ADR-011** 渲染循环改用 `NSView.displayLink(target:selector:)`；`CVDisplayLink` 已于 macOS 15.0 弃用，列入禁改项 7。补部署目标（最低 macOS 14.0，验收在 26）、`preferredFrameRateRange` 降帧、`occlusionState` 判遮挡、`com.apple.screenIsLocked` 判锁屏、`powermetrics` 需 root
- **ADR-012** 模型名订正为 `gpt-image-2`（16 处）；查实其 `background` enum 只有 `auto` / `opaque`，**不支持透明背景**，v0 试片改用 `gpt-image-1.5` + `background="transparent"`，量产路线留给试片定。SPEC 补真 alpha 要求与抠图边缘验收
- **ARCHITECTURE「二、点击穿透」重写**：原稿把跨进程穿透归因给 `hitTest` 返回 `nil`，事实是穿透由 WindowServer 按窗口逐像素 alpha 在事件进本进程之前判定，`hitTest` 只负责判命中哪只。同步订正 ADR-002 的 Tradeoff，新增禁改项 6（禁全屏非透明填充），`ignoresMouseEvents` 从「禁用」放宽为「事件驱动的兜底开关」
- **产出落点收口**：`canonical/` 三视图入 `pets/<pet-id>/canonical/`、prompt 规格入 `assets/prompts/`、评审记录入 ADR。原稿这三样默认全落在 gitignore 的 `assets/trials/` 里

### Changed（Maxwell 拍板，ADR-013）
- **开源公开**：宠物名字 / 参考照片 / 立绘 / 性格与关系数据全部入 git，计划推 GitHub 公开仓。`.gitignore` 只留构建产物。加 MIT LICENSE
- **拆掉红线体系**：CORE 的六条「绝不」压成两条**设计前提**（不抢焦点 / idle 不掉电）；ARCHITECTURE 的七条禁改项改写成「几个反直觉的点」（措辞从禁令改成会省时间的事实）；CLAUDE.md / AGENTS.md / HANDOFF 里的红线复述全部删除，每条只在一处展开
- 两条被降级的约束**保留在 ROADMAP 的 v1 验收清单里**，靠验收兜住而不是靠禁令（ADR-013 Tradeoff）

### 现状
零代码零素材。下一个闸口 = v0 画风试片（见 ROADMAP），阻塞于参考照片。
