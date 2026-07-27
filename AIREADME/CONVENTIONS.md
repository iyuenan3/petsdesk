# CONVENTIONS · petsdesk

> ⚑ 立项占位。代码约定待 Codex 落下第一版 Swift 后补全（命名、文件组织、测试策略）。
> 以下是**立项时已经能定死的**部分。

## 命名
- `pet-id`：小写英文 slug，连字符分隔，与目录名一致（`xiaohua` / `da-bai`）。**一旦定下不改**，`relations.json` 靠它引用。
- 帧文件：`<state>_<两位序号>.png`，序号从 `00` 起，中间不许断号。
- 中文名只出现在 `pet.json` 的 `name` 字段和 UI 上，不参与任何路径或标识。

## 素材
- 一律 PNG 带**真 alpha 通道**（非棋盘格 / 白底烤进像素），边缘不留白底。alpha 来源与抠图验收见 `AIREADME/SPEC.md`「图像规范」。
- 按 `@3x` 出图（基准 120pt → 360px 高）。
- 定稿的风格 prompt 规格落 `assets/prompts/<style>.md`（**入 git**）；canonical 三视图落 `pets/<pet-id>/canonical/`（**入 git**）。`assets/reference/` 与 `assets/trials/` 是 gitignore 的，任何要长期留存的产物都不许留在那里。
- **同一只的所有帧共用同一画布尺寸与同一脚底锚点**，否则播放会抖。
- 朝向一律画**朝右**，朝左由渲染器翻转，不出两套素材。

## 偏好模式
- **数据驱动优先**：任何「这只猫特别怎样」的行为都应该是 `pet.json` 里的参数，不是代码里的分支。
- **失败要软**：某只宠物包损坏 / schema 不认识，跳过这只并记日志，不崩溃、不影响其他宠物。
- 未知 JSON 字段一律忽略，不报错（素材侧可以走在代码前面）。

## 禁用模式
- ❌ 代码里出现任何一只宠物的名字、花色或专属逻辑（见 ARCHITECTURE 禁改项 2）。
- ❌ `Timer` 驱动渲染循环，❌ `CVDisplayLink`（macOS 15 起已弃用）。统一用 `NSView.displayLink(target:selector:)`。
- ❌ **定时轮询**鼠标位置来切换 `ignoresMouseEvents`（丢事件 + 破坏 idle 零功耗）。穿透主路径是窗口 alpha，`ignoresMouseEvents` 只作事件驱动的兜底开关，见 ARCHITECTURE「二、点击穿透」。
- ❌ 给 contentView 或其 layer 铺任何**覆盖全屏的非透明填充**（含调试底色、蒙层、渐晕）。会让 WindowServer 吞掉整屏点击，见 ARCHITECTURE 禁改项 6。
- ❌ 任何出站网络调用，包括「检查更新」「崩溃上报」。
- ❌ 把 `assets/reference/` 下的原始照片提交进 git。

## 中文写作
本项目所有中文产出（文档、commit message、UI 文案）**不使用破折号**（`——` / `—`），改用逗号、句号、冒号或括号。
