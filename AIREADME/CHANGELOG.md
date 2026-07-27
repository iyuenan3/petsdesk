# CHANGELOG · petsdesk（倒序）

> 版本块 = 版本 + 日期 + Added / Changed / Fixed / Removed / Deprecated。理由链 DECISIONS。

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
