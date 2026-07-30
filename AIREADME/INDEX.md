# petsdesk · 桌面宠物 · AIREADME
> 个人优先的 macOS 多宠桌面陪伴 app，Maxwell 家 7 猫 2 狗是首个完整家庭包 ｜ 生命周期: 技术原型
> last-synced: v0.1.15 working tree · 2026-07-30
<!-- 五百后续动作统一使用 Hatch Pet 完整身体动作行；骨骼、切腿、光流和自动补间路线停止。 -->

## 状态

| 文件 | 状态 | 摘要 |
|---|:--:|---|
| CORE | ✅ | 远距离家庭陪伴；个人优先；完整九宠 MVP；素材与代码分离；不接 agent 状态 |
| RELATIONS | ✅ | MVP 只依赖 macOS 系统框架与本地家庭包；外部素材工具不进入运行时 |
| ARCHITECTURE | ⚑ | 被动舞台、每宠物交互窗口、共享世界与单宠 PNG/CALayer 预览已实现；五百首轮十项动作已接入桌面预览，正式触发语义、九宠动画和外接屏待验收 |
| PRD | ✅ | 真实用户背景、自由与专注模式、渐进提醒、边缘收纳、道具、多显示器和成功标准 |
| DECISIONS | ✅ | ADR-001..037；ADR-035 记录首个正式奔跑动作，ADR-036 记录 Hatch Pet 统一生产路线，ADR-037 记录通用动作预览与行为语义边界 |
| SPEC | ⚑ | 家庭包 v1 draft 已有加载、校验和本地覆盖实现，待正式九宠包验证 |
| ROADMAP | ✅ | Now 单宠技术原型，Next 双宠行为原型，MVP 完整九只，后续问卷与真实音效 |
| CONVENTIONS | ✅ | 家庭包、数据分层、Swift 模块、确定性测试和人工验收边界 |
| MEMORY | ⚑ | 已记录 SwiftPM、入口文件、窗口输入、目标机复验，以及分层骨骼素材和局部放大验收的实际踩坑 |
| CHANGELOG | ✅ | v0.0.0 立项；v0.1.5 平台稳定性；v0.1.6 五百首只试片；v0.1.7 五百首次上桌；v0.1.8/9 骨骼试验；v0.1.10 首个正式奔跑动作与睡觉姿势；v0.1.11 Hatch Pet 统一路线；v0.1.12 联合审核包；v0.1.13 groom 单爪返工；v0.1.14 首轮动作包全部通过；v0.1.15 获批动作接入桌面预览 |
| DEPLOYMENT | ⚑ | SwiftPM 原型可运行；`.app` 打包、签名、导入 UI 和分发待实现 |

## 当前产品结论

- Maxwell 与九只宠物分隔杭州、云南，产品目标是远距离家庭陪伴。
- 启动默认九只全部放出；键鼠闲置阈值可配置，默认 5 分钟。
- “隐藏全部”开始专注会话，“全部放出”结束；提醒宠物数量逐轮增加。
- 每只宠物占用紧贴素材的一小块交互区域，宠物窗口之外不妨碍下层应用。
- MVP 必须包含完整 7 猫 2 狗；单宠和双宠只是内部原型。
- 朋友自行提供合规家庭包，app 不负责原始照片生成。
- 五百 C1 画风、首张坐姿、睡觉姿势和 16 帧 `run` 已经确认；睡觉动作使用完整姿势锚点加程序化呼吸，`run` 保留相位跨度不均的已接受警告。完整慢走骨骼路线已经停止，仍没有获批的 `walk`。
- 五百后续动作和其余八只宠物统一使用 Hatch Pet 完整身体动作行，不再尝试骨骼、切腿、光流或自动补间。Codex 固定图集保留兼容，PetsDesk 使用可变帧母版。
- 五百 `run`、`sleep`、`greet`、`jump`、`idle`、`disappointed`、`beg`、`groom`、`inspect` 与 16 方向 `look-at` 已由 Maxwell 全部通过并接入预览家庭包。其余八只宠物和正式九宠动画尚未制作，六项新动作的自主触发语义仍待讨论。

## 按任务读

- 跨项目了解 → CORE + RELATIONS
- 讨论产品或验收 → PRD + ROADMAP
- 接手实现 → CORE → PRD → SPEC → ARCHITECTURE → DECISIONS ADR-014..036
- 修改家庭包或导入能力 → SPEC + CONVENTIONS + ADR-016
- 修改窗口、输入或多显示器 → ARCHITECTURE + ADR-015 / 017 / 021 / 022
- 修改行为、性格或关系 → PRD「Personality and relationships」+ SPEC + ADR-016
- 部署、目录或功耗 → DEPLOYMENT + ARCHITECTURE
- 查看历史 → CHANGELOG + DECISIONS；实际事故 → MEMORY
