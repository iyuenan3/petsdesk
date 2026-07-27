# petsdesk · 桌上九只 · AIREADME
> 个人优先的 macOS 多宠桌面陪伴 app，Maxwell 家 7 猫 2 狗是首个完整家庭包 ｜ 生命周期: pre-code
> last-synced: acade71 · 2026-07-28
<!-- 2026-07-28 根据 Maxwell 需求访谈重建产品基线，并创建 GitHub 公开仓库。 -->

## 状态

| 文件 | 状态 | 摘要 |
|---|:--:|---|
| CORE | ✅ | 远距离家庭陪伴；个人优先；完整九宠 MVP；素材与代码分离；不接 agent 状态 |
| RELATIONS | ✅ | MVP 只依赖 macOS 系统框架与本地家庭包；外部素材工具不进入运行时 |
| ARCHITECTURE | ⚑ | 每显示器舞台 + 共享模拟世界 + 数据驱动行为；窗口与输入机制待目标机原型验证 |
| PRD | ✅ | 真实用户背景、自由与专注模式、渐进提醒、边缘收纳、道具、多显示器和成功标准 |
| DECISIONS | ✅ | ADR-001..018；ADR-014..018 记录 2026-07-28 产品基线重建及对旧结论的订正 |
| SPEC | ⚑ | 家庭包 v1 draft：素材、行为档案、能力与定向关系契约，待九宠 MVP 验证 |
| ROADMAP | ✅ | Now 单宠技术原型，Next 双宠行为原型，MVP 完整九只，后续问卷与真实音效 |
| CONVENTIONS | ⚑ | 家庭包、数据分层与行为约定已定；Swift 代码与测试约定待原型补充 |
| MEMORY | ⚑ | 尚无实战事故，保留目标 macOS、多显示器、命中与可见性预判风险 |
| CHANGELOG | ✅ | v0.0.0 立项；v0.0.1 产品基线重建 |
| DEPLOYMENT | ⚑ | GitHub 公开仓 + 纯本地 app + 可导入家庭包；实际目录、签名与最低系统待原型定稿 |

## 当前产品结论

- Maxwell 与九只宠物分隔杭州、云南，产品目标是远距离家庭陪伴。
- 启动默认九只全部放出；键鼠闲置阈值可配置，默认 5 分钟。
- “隐藏全部”开始专注会话，“全部放出”结束；提醒宠物数量逐轮增加。
- 宠物可见像素接收点击，透明空白区域不妨碍下层应用。
- MVP 必须包含完整 7 猫 2 狗；单宠和双宠只是内部原型。
- 朋友自行提供合规家庭包，app 不负责原始照片生成。

## 按任务读

- 跨项目了解 → CORE + RELATIONS
- 讨论产品或验收 → PRD + ROADMAP
- 接手实现 → CORE → PRD → SPEC → ARCHITECTURE → DECISIONS ADR-014..018
- 修改家庭包或导入能力 → SPEC + CONVENTIONS + ADR-016
- 修改窗口、输入或多显示器 → ARCHITECTURE + ADR-015 / 017
- 修改行为、性格或关系 → PRD「Personality and relationships」+ SPEC + ADR-016
- 部署、目录或功耗 → DEPLOYMENT + ARCHITECTURE
- 查看历史 → CHANGELOG + DECISIONS；实际事故 → MEMORY
