# petsdesk · 桌面宠物 · AIREADME
> 个人优先的 macOS 多宠桌面陪伴 app，Maxwell 家 7 猫 2 狗是首个完整家庭包 ｜ 生命周期: 技术原型
> last-synced: v0.1.4 working tree · 2026-07-28
<!-- 2026-07-28 完成目标机真实鼠标、跨应用焦点与无重叠收纳验收。 -->

## 状态

| 文件 | 状态 | 摘要 |
|---|:--:|---|
| CORE | ✅ | 远距离家庭陪伴；个人优先；完整九宠 MVP；素材与代码分离；不接 agent 状态 |
| RELATIONS | ✅ | MVP 只依赖 macOS 系统框架与本地家庭包；外部素材工具不进入运行时 |
| ARCHITECTURE | ⚑ | 每显示器被动舞台 + 每宠物交互窗口 + 共享模拟世界已实现；基础输入已验收，Space、热插拔和功耗待验收 |
| PRD | ✅ | 真实用户背景、自由与专注模式、渐进提醒、边缘收纳、道具、多显示器和成功标准 |
| DECISIONS | ✅ | ADR-001..023；ADR-021 记录交互窗口修复，ADR-023 记录底部窗口与路径约束 |
| SPEC | ⚑ | 家庭包 v1 draft 已有加载、校验和本地覆盖实现，待正式九宠包验证 |
| ROADMAP | ✅ | Now 单宠技术原型，Next 双宠行为原型，MVP 完整九只，后续问卷与真实音效 |
| CONVENTIONS | ✅ | 家庭包、数据分层、Swift 模块、确定性测试和人工验收边界 |
| MEMORY | ⚑ | 已记录 SwiftPM、入口文件、整屏鼠标门控、Computer Use 权限与目标机复验 |
| CHANGELOG | ✅ | v0.0.0 立项；v0.0.1 产品基线；v0.1.0 技术底座；v0.1.1 交互修复；v0.1.2 验收探针；v0.1.3 防重叠；v0.1.4 目标机验收 |
| DEPLOYMENT | ⚑ | SwiftPM 原型可运行；`.app` 打包、签名、导入 UI 和分发待实现 |

## 当前产品结论

- Maxwell 与九只宠物分隔杭州、云南，产品目标是远距离家庭陪伴。
- 启动默认九只全部放出；键鼠闲置阈值可配置，默认 5 分钟。
- “隐藏全部”开始专注会话，“全部放出”结束；提醒宠物数量逐轮增加。
- 每只宠物占用紧贴素材的一小块交互区域，宠物窗口之外不妨碍下层应用。
- MVP 必须包含完整 7 猫 2 狗；单宠和双宠只是内部原型。
- 朋友自行提供合规家庭包，app 不负责原始照片生成。
- 当前原型用九只矢量占位宠物，正式九宠素材尚未生成或定稿。

## 按任务读

- 跨项目了解 → CORE + RELATIONS
- 讨论产品或验收 → PRD + ROADMAP
- 接手实现 → CORE → PRD → SPEC → ARCHITECTURE → DECISIONS ADR-014..022
- 修改家庭包或导入能力 → SPEC + CONVENTIONS + ADR-016
- 修改窗口、输入或多显示器 → ARCHITECTURE + ADR-015 / 017 / 021 / 022
- 修改行为、性格或关系 → PRD「Personality and relationships」+ SPEC + ADR-016
- 部署、目录或功耗 → DEPLOYMENT + ARCHITECTURE
- 查看历史 → CHANGELOG + DECISIONS；实际事故 → MEMORY
