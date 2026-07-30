# CHANGELOG · petsdesk（倒序）

> 版本块 = 版本 + 日期 + Added / Changed / Fixed / Removed / Deprecated。理由链 DECISIONS。

## v0.1.17 · 2026-07-30 · 五百 walk 候选拒绝

### Changed
- Maxwell 拒绝 `walk-v6-eye-level-13f`，该候选保留作对照，不替换已批准的真实视频运动源
- 停止继续用提示词迭代修补同一来源，下一输入改为固定机位、平视侧面的真实行走视频

### Root cause
- 原视频略带俯拍，完整身体生成需要逐帧重新解释侧视解剖
- 相机与渲染一致性虽有改善，但步态连续性和肢体相位仍未达到视觉验收标准

## v0.1.16 · 2026-07-30 · 五百 walk 完整身体视觉候选

### Added
- `walk-v6-eye-level-13f`：基于已批准真实视频运动周期制作的 13 帧、12 FPS、右向侧视完整身体视觉候选
- 确定性构建脚本、透明运行帧、桌面尺寸 GIF、接触表、机械报告与独立自审

### Changed
- 动作映射把 `walk` 标记为视觉候选待验收，继续保留 v5 真实视频运动源为已批准运动基线
- 新候选不替换正式家庭包中的安全回退，也不提前进入自主行为

### Verification
- 13 张运行帧均为 192 × 208 RGBA，没有触碰画布边缘
- 家庭包命令行校验通过
- 自审记录时间间距和首尾接缝警告，等待 Maxwell 以实际动画效果决定是否通过

## v0.1.15 · 2026-07-30 · 五百获批动作接入桌面预览

### Added
- 将 `idle`、`greet`、`jump`、`disappointed`、`beg`、`groom`、`inspect` 和 16 方向 `look-at` 确定性归一化到五百预览家庭包的 720 × 614 公共画布
- `prepare_wubai_hatch_actions.py`：只读取已通过的完整身体帧与原始方向图集，统一尺度、注册点和文件命名
- `PETSDESK_PREVIEW_ACTIONS` 与 `PETSDESK_PREVIEW_ACTION_SECONDS`：在不改变正式行为评分的前提下轮播任意家庭包动画
- `look-at` 桌面预览根据鼠标相对宠物窗口的位置选择顺时针 16 方向帧

### Changed
- 五百预览包的 `idle` 和 `groom` 已进入正常行为解析，连同既有 `run`、`sleep` 可由当前行为系统自然调用
- 已否决的 v25 骨骼 `walk` 不再被家庭包清单引用，`walk` 暂用获批 `idle` 首帧作为静态安全回退
- 程序化呼吸只用于单帧 `idle`、`sleep` 或抚摸回应，不再叠加到已有逐帧动画

### Verification
- 五百预览家庭包校验通过，十项动作共 89 张运行帧均可解析
- 55 项 Swift 测试通过，Release 构建通过
- 十动作桌面轮播已启动，等待 Maxwell 完成实际比例、切换节奏、视线跟随和交互打断验收

## v0.1.14 · 2026-07-30 · 五百首轮动作包全部通过

### Changed
- Maxwell 已确认单爪舔舐版 `groom` v2 通过
- `groom` 从待复核进入 `approved-master`，五百首轮十项动作全部通过并锁定
- 下一阶段从动作候选制作转为把获批母版接入五百预览家庭包

### Verification
- `groom` v2 的用户验收记录写入 `qa/user-acceptance-v2.json`
- 动作请求、自审、动作映射和联合审核清单均已更新为 `approved`
- `groom` v1 的换爪反馈、v2 源图后半段失败和最终完整帧选择策略继续保留

## v0.1.13 · 2026-07-30 · 联合审核结果与 groom 单爪返工

### Changed
- Maxwell 已通过 `idle`、`disappointed`、`beg`、`inspect` 和 16 方向 `look-at`，加上此前定稿的 `run`、`sleep`、`greet` 与 `jump`，九项动作进入锁定状态
- `groom` 从舔爪洗脸改为只反复舔同一只前爪，不再包含擦脸或交换爪子的语义
- `groom` v2 只选择源图第 0 至 3 张完整身体帧，并按 `0,1,2,3,3,2,1,0` 往返播放

### Fixed
- 拒绝 `groom` v1 的前爪交换问题
- v2 生成源后半段仍在擦脸时换爪，因此没有把整行误标为通过；最终候选删除后半段并保留同一活动前爪

### Verification
- `groom` v2 共 8 张 192 × 208 RGBA 帧，非空、边缘裁切和组件检查通过
- 逐帧视觉检查确认画面左侧前爪始终活动，另一只前爪始终支撑，没有擦脸动作
- 相邻帧 RMS 为 49.6575、69.9692、64.5367、0、64.5367、69.9692、49.6575、0，首尾接缝 RMS 为 0
- 最终帧只做完整身体帧选择与重排，没有插值、切肢体、局部形变或骨骼

## v0.1.12 · 2026-07-30 · 五百 Codex Pet 动作联合审核包

### Added
- 五条 8 帧完整身体动作候选：`idle`、`disappointed`、`beg`、`groom` 和 `inspect`
- 统一联合审核包：120pt 动图、逐帧接触表、16 方向注视表、机械检查结果与动作级自审
- `inspect` 三轮源图修复记录，保留中央过渡缺失、尾巴换侧和双侧尾巴等失败证据

### Changed
- `idle`、`failed→disappointed`、`waiting→beg`、`running→groom`、`review→inspect` 与 `look-at` 从制作中进入待 Maxwell 联合审核
- `inspect` 在两次尾巴锁定重试失败后改用完整身体帧选择，按右看、回中、左看、回中的顺序重排，不使用插值、切肢体或局部修图

### Verification
- 五条时间动作均为 8 张 192 × 208 RGBA 帧，完成非空、边缘裁切、组件提取与 120pt 预览检查
- `idle`、`beg`、`groom` 和 `inspect` 的首尾连续性完成复核；`disappointed` 按单次播放验收，不把 GIF 回环接缝作为产品闸门
- 16 方向注视复用 Hatch Pet v2 已通过图集校验、色键去边、方向盲测、连续性和独立视觉检查的现有结果
- `run`、`sleep`、`greet` 和 `jump` 保持已通过并锁定，本轮没有重新生成

## v0.1.11 · 2026-07-30 · Hatch Pet 统一动作生产路线

### Added
- ADR-036：以 Hatch Pet v2 包作为五百 canonical 身份、固定动作关键姿势和 16 方向视线基线
- `hatch-pet-action-pack-v1`：Codex 固定图集与 PetsDesk 可变帧母版的双层动作计划
- Codex 状态到 PetsDesk 陪伴行为的映射：`greet`、`jump`、`disappointed`、`beg`、`groom`、`inspect` 与 `look-at`

### Changed
- 后续每次只完善一条完整身体动作行，PetsDesk 母版不受 Codex 固定行帧数限制
- 骨骼、切腿、局部肢体绑定、光流和自动补间不再进入 Maxwell 家庭包候选
- 原 `codex-pet-v0` 保留为不可覆盖基线，新版本和高帧母版在独立目录演进

### Removed
- 从当前开发机卸载 Blender 5.2.0，并清除只用于 ADR-033 诊断的 `rife-ncnn-vulkan` 临时目录和 Blender 安装缓存
- 仓库内 `.blend`、失败帧、工具脚本和 ADR 证据继续保留，不从项目历史删除

### Verification
- 原 Hatch Pet v2 包的九个标准动作行、16 方向视线、图集校验和最终视觉 QA 均已存在
- `action-map.json` 明确记录每个固定状态的 PetsDesk 语义、目标帧数、播放方式和当前状态
- Maxwell 明确同意重新解释 agent 状态，并要求后续统一使用 Hatch Pet 方案
- Maxwell 已查看 120pt 桌面预览并通过五百 8 帧 `greet` 动作，原 4 帧抬爪行完成首个高帧母版升级
- Maxwell 已查看 120pt 桌面预览并通过五百 8 帧 `jump` 动作，完整保留蓄力、腾空、下降和落地轨迹
- 卸载后已确认 `blender` 命令、Blender.app、Homebrew Cask 目录和项目专用 RIFE 临时目录均不存在；`ffmpeg` 与 Python 等通用依赖保留

## v0.1.10 · 2026-07-30 · 五百首个正式奔跑动作与睡觉姿势

### Added
- 将 Maxwell 选定的 16 帧首尾修复版定稿为五百 `run`，并以统一变换归一化到 720 × 614 公共画布
- `prepare_wubai_selected_run.py`：保留源相位、顺序和空间偏移，只做公共画布与显示尺度接入
- 将 Maxwell 通过的睡觉姿势锚点定稿为 `sleep_00.png`，并由 `prepare_wubai_selected_sleep.py` 确定性接入公共画布
- ADR-035：记录用户视觉选择优先于单一时间均匀性指标的有界例外

### Changed
- 五百预览包增加 `run` 能力与 16 帧动画，约 16.67 FPS、960 毫秒循环、115pt/s 基准速度
- `sleep` 不再回退到坐姿，改用完整睡觉姿势锚点并保留运行时轻微呼吸
- v2 的相位跨度不均从淘汰条件改为已接受警告；v4 连续运动模板保留为研究资产，不再等待验收
- 完整慢走路线仍未获批，正式 `run` 不替代 `walk`

### Verification
- 16 张正式帧均为 720 × 614 RGBA，未触碰画布边缘
- 正式帧保留选定源的完整顺序，没有生成、插值、删帧或重排
- Maxwell 在并排比较后明确选择 v2 首尾修复版并同意定稿
- Maxwell 查看 120pt 桌面预览后明确通过睡觉姿势锚点

## v0.1.9 · 2026-07-29 · 停止五百照片式骨骼慢走路线

### Changed
- ADR-030：v25 因躯体—四肢视觉割裂不通过真人闸门；v26 的 C1 原图四肢重拆仍会露出内部三角切片，二维骨骼路线停止
- 保留全部 v1...v26 帧、GIF、Blender 源和工具作为可复现的失败证据，不把机械检查通过包装成正式动作完成
- 保留通用 PNG/CALayer 播放、alpha 命中与 `animation.speed` 同步能力；这些运行时能力不依赖未来选择逐帧、专业 2D 绑定或 3D 制作

### Deprecated
- 不再继续用自动蒙版、坐标和权重微调把照片式 C1 强行改造成完整慢走角色
- 家庭预览包中的 v25 `walk` 只能用于历史技术复现，不能作为五百获批走路素材

### Verification
- Maxwell 明确判断当前拟真目标已经接近专业游戏 CG 制作，并要求停止
- v26 内部接触表可见根部三角切片，未进入桌面验收
- 骨骼动画 goal 以受阻状态结束，未虚报完成

## v0.1.8 · 2026-07-28 · 五百慢走骨骼技术验证

### Added
- 五百分层骨骼素材准备与离线渲染管线：`prepare_wubai_bone_rig.py` 补齐遮挡身体，`wubai_layered_bone_walk.py` 建立完整腿网格、三段腿骨、脚掌锁定、猫科侧序四拍与三段尾巴
- 12 相位、12 fps 的慢走 v25 候选，以及头颈、腹线和四肢局部慢放评审图；输出仍是家庭包可直接播放的普通 RGBA PNG
- `verify_wubai_bone_walk.py`：检查公共画布、脚底基线、显著 alpha 连通体、猫科侧序、左右腿前后互换、轮廓面积和素材步幅与 manifest `speed` 的一致性
- ADR-029：内容生产侧使用离线二维骨骼，运行时不引入骨架，并按实际移动速度同步位移动画帧率

### Changed
- C1 的头、脖子、肩胸、背部和腹线改为不可拆开的连续可见身份层；生成躯干仅藏在其后补透明空洞，四个腿根保留短圆弧毛皮袖口
- 前腿按肩、肘、腕三段，后腿按髋、膝、跗三段绑定；权重只在关节附近窄带过渡，脚掌末端保持朝向
- `animations[*].speed` 明确为素材在声明 `fps` 下的基准桌面速度，`ImagePetView` 以实际移动速度与该值之比连续调整播放速率
- 五百内部预览包的 `walk` 已替换为 v25 12 帧待验收候选；普通九宠占位启动路径保持不变

### Fixed
- 修复早期自动切腿只有脚尖抽动、腿根缺像素和上下腿硬接缝的问题
- 修复 v9 独立生成头与 C1 脖子不匹配形成假领圈的问题；该问题由 Maxwell 在放大检查中发现
- 修复 v16 同肩和同髋左右腿根相距过远、侧视腿不会交叉的问题
- 修复 v18 对角触地顺序和整块硬板躯干导致的非猫科步态
- 修复 v20 两骨自动距离权重造成的腕部融化、腿部拉宽和后腿弧形畸变
- 修复 v22 生成躯干与独立四肢直接拼接造成的腹线割裂
- 修复窗口平移速度与脚步素材速度脱节导致的滑步

### Verification
- v25 共 12 张 720 × 614 RGBA 帧；脚底 y=591...593，最大漂移 2 像素，每帧 1 个显著 alpha 连通体
- 触地顺序为近后、近前、远后、远前；左右前腿脚掌横向差覆盖 -121.56...81.56 像素，左右后腿覆盖 -66.56...136.56 像素
- 整体轮廓面积变化 5.17%
- 130 像素步幅、64% 支撑相与 120pt 显示高度换算为 39.70pt/s，与 manifest `speed=40` 的误差小于 1%
- 五百预览家庭包校验通过，55 项 Swift 测试通过

### Still pending
- Maxwell 对 v25 真实桌面尺寸下头颈、躯干与四肢接缝、腿部形变、慢走节奏、锁脚和整体触感的最终明确确认
- 该确认通过后才能把本轮称为五百首个已验收位移动作；当前只称机械闸门通过的候选
- 趴卧、蜷睡、仰睡、被拎、跑跳、道具和双宠交互等后续动作，以及正式动画的 GPU 与电量回归

## v0.1.7 · 2026-07-28 · 五百首次进入真实桌面运行时

### Added
- `PetRenderAssets` 与 `ImagePetView`：家庭包动画解析、CALayer 帧显示、按速度水平翻转、当前帧 alpha 命中、图像与掩码缓存
- `InteractivePetView`：占位和 PNG 外观共享点击、延时抚摸、拖拽与收纳输入链路
- `households/maxwell-wubai-preview.petsdesk-family/`：只含五百 C1 站姿与已批准坐姿的单宠内部预览包
- `tools/prepare_wubai_preview.py`：确定性裁切、缩放、公共画布和脚底基线对齐，不调用素材生成
- `PETSDESK_PNG_RENDERER=1` 显式预览开关；普通启动保持九只矢量占位
- ADR-028：数据驱动图片渲染、预览隔离和单张素材闸门的实现边界

### Changed
- 五百两张批准图归一化为 720 × 614 公共画布，脚底统一到 y=593，默认显示高度 120pt
- `canvas` 与 `feetAnchor` 明确使用左上角原点的 PNG 像素坐标
- 静止、睡眠与抚摸状态加入以脚底为支点的轻微程序化呼吸
- 边缘偷看暂时使用批准的正面坐姿；左右收纳时强制把头部一侧朝向屏内，不再任由到达边缘前的速度决定露出屁股或尾巴

### Verification
- 五百预览家庭包通过 schema、必备能力、PNG alpha、公共画布与帧尺寸校验
- 55 项 Swift 测试、Release 构建与 `git diff --check` 通过
- 目标机只创建一个 141 × 120 点五百交互窗口
- 运行日志已经记录单击回应、开始拖拽、连续拖动和结束拖拽

### Still pending
- Maxwell 对实际桌面尺寸、透明边缘、站坐切换、转向、抚摸和边缘偷看的主观验收
- 五百专用边缘偷看姿势与头部锚点；当前坐姿是无需新增图片的安全回退
- 五百趴卧、蜷睡、仰睡、被拎和走路关键帧，以及眨眼、耳朵与尾巴分层素材
- 其余八只宠物与正式九宠动画功耗

## v0.1.6 · 2026-07-28 · 五百首只真实素材试片

### Added
- `assets/trials/wubai/`：五百 52 张真实照片的档案与视觉基线、三画风提示词、原始候选、修正版候选和选择记录
- 两段真实 MOV 动作参考：慢速探索、嗅闻、前爪探查、转身、逗猫棒视线追踪与短距离追逐；原件因包含地点元数据不进入开源仓库
- 粗描边、像素和柔和半拟真三种同姿态试片，以及明暗背景与当前 Macintosh Blue 壁纸的 120pt 对比
- C1 正面坐姿一致性闸门、真实姿势对照、评审图和可追溯提示词
- ADR-027：Maxwell 家庭包 C1 画风、单张姿势闸门与少量姿势锚点加分层动画路线

### Changed
- 第一轮 C 锁为 Maxwell 家庭包唯一画风母版；第二轮 A 只作 120pt 可读性参考
- 素材生产改为一次只制作并验收一张，必须同时引用 C1 与真实同姿势照片
- “更有触感”明确为保留 C1 的柔软体积，不继续增加照片式毛发锐度、密度或光泽

### Verification
- 已读取并检查本地 `五百/` 素材目录中的全部 52 张 JPEG
- 三种同姿态画风已在 120pt 和真实壁纸场景中比较
- Maxwell 确认第一轮 C 为当前最满意画风、第二轮 A 可保留，并确认 C1 坐姿纠偏 01 通过
- Maxwell 同意后续采用少量完整姿势锚点与分层二次动画，不独立批量生成完整逐帧动画

### Still pending
- 五百其余正式姿势锚点、canonical 视图、正式运行时 alpha 与动画包
- 其余六猫两狗的素材、真实档案与关系
- 正式九宠动画的 GPU、电量和真实工作日注意力验收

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
