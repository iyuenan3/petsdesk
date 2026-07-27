# SPEC · petsdesk · 宠物包格式 v0（draft）

> ⚑ **draft，未经实现验证**。这是素材侧（Codex + gpt-image-2）与渲染器侧唯一的交接契约。
> v1 跑通第一只之后按实际需要定稿，定稿前 Codex 可以改，**但改了必须同步改这份文件**。
> 渲染器只认这份契约，不硬编码任何一只宠物（见 ARCHITECTURE「几个反直觉的点」第 5 条）。

## 目录布局

```
pets/
  relations.json          # 全局关系矩阵
  <pet-id>/               # pet-id = 小写英文 slug，如 xiaohua
    pet.json              # 元数据 + 性格 + 状态机 + 图层
    portrait.png          # 托盘点名菜单用的头像，正方形，@2x
    canonical/            # 生产期真相源：三视图。ADR-007 派生所有帧靠它
      front.png  side.png  back.png
    frames/               # 帧图，PNG 带 alpha
      idle_00.png
      walk_00.png ...
    layers/               # 可选，分层素材
      body.png  tail.png  ear_l.png  eye_open.png  eye_closed.png
```

> `canonical/` 是**构建期资产，渲染器不加载**，但要随宠物包一起进 git。
> 三视图由不可再生的家庭照片经多轮生成而来，丢了这只宠物就再也无法一致地补帧（ADR-007 的一致性链直接断掉）。

## 图像规范
- 格式 PNG，带**真 alpha 通道**（不是把棋盘格或白底烤进像素里）
- **alpha 来源必须显式注明**：模型原生透明，还是出不透明图后抠图。⚠️ `gpt-image-2` 的 `background` 参数只有 `auto` / `opaque`，**不支持 `transparent`**；仍原生支持的是 `gpt-image-1.5`。见 ADR-012
  - **走抠图路线时**追加边缘验收：放大到 100% 无白边残留、半透明羽化过渡不超过 2px，且必须在**深色和浅色两种壁纸上各看一遍**（白边只在深色壁纸上暴露，这是最容易漏的一关）
- 出图按 `@3x` 出（基准显示高度 120pt → 素材 360px 高），渲染时下采样
- 所有帧**必须共用同一画布尺寸与同一脚底锚点**，否则播放时会抖
- 朝向：素材一律画**朝右**，朝左由渲染器水平翻转，不出两套

## pet.json

```jsonc
{
  "schema": 1,
  "id": "xiaohua",
  "name": "小花",
  "species": "cat",              // cat | dog

  "art": {
    "style": "flat-outline",     // v0 试片选定后填
    "canvas": [360, 360],        // 帧画布像素尺寸（@3x）
    "baseHeight": 120,           // 屏上逻辑高度 pt
    "feetAnchor": [180, 348]     // 脚底锚点（画布坐标），贴地与落地物理用它
  },

  "personality": {
    "energy": 0.8,               // 0-1 活泼度 → walk/run 权重、投喂谁先到
    "clingy": 0.6,               // 0-1 粘人度 → 撸的触发阈值、是否主动靠近鼠标
    "sleepiness": 0.5,           // 0-1 睡眠占比
    "boldness": 0.3,             // 0-1 胆量 → 受惊概率、消气时长、遇狗是否躲
    "nocturnal": 0.2,            // 0-1 夜行性 → 出勤轮换的时段权重
    "anchor": "bottom-left",     // 常驻位置偏好
    "signature": ["chase-tail", "loaf"]   // 招牌动作，映射到 states 里的可选状态
  },

  "states": {
    "idle":     { "frames": ["idle_00", "idle_01"], "fps": 4, "loop": true },
    "walk":     { "frames": ["walk_00", "walk_01", "walk_02", "walk_03"],
                  "fps": 8, "loop": true, "speed": 40 },   // speed = pt/s
    "sit":      { "frames": ["sit_00"], "loop": true },
    "sleep":    { "frames": ["sleep_00", "sleep_01"], "fps": 1, "loop": true },
    "happy":    { "frames": ["happy_00", "happy_01"], "fps": 6, "loop": true },
    "startled": { "frames": ["startled_00"], "fps": 8, "loop": false },
    "held":     { "frames": ["held_00", "held_01"], "fps": 4, "loop": true },
    "falling":  { "frames": ["falling_00"], "loop": false }
  },

  "layers": {                    // 可选。有则程序化二次动画接管，帧数可大幅减少
    "body": "body.png",
    "tail":  { "src": "tail.png",  "pivot": [140, 300], "sway": { "amp": 8, "hz": 0.5 } },
    "ear_l": { "src": "ear_l.png", "pivot": [150, 90],  "twitch": { "interval": [4, 12] } },
    "eye":   { "open": "eye_open.png", "closed": "eye_closed.png",
               "blink": { "interval": [3, 8], "dur": 0.12 } }
  },

  "hitbox": "alpha"              // alpha = 按当前帧不透明像素判命中（唯一取值）
}
```

### 字段约定
- 缺省即禁用：没有 `layers` 就是纯逐帧；某个 state 缺失就不进入该状态
- `personality` 全部 0-1，缺省 0.5
- **未知字段渲染器必须忽略而不是报错**（素材侧走在前面时不能卡住）

## relations.json

```jsonc
{
  "schema": 1,
  "pairs": [
    { "a": "xiaohua", "b": "damao",  "relation": "bond",   "weight": 0.9 },
    { "a": "xiaohua", "b": "dabai",  "relation": "fear",   "weight": 0.7 },
    { "a": "damao",   "b": "erhei",  "relation": "chase",  "weight": 0.5 }
  ]
}
```

- `relation`：`bond`（贴贴，会主动靠近同睡）｜ `chase`（追赶）｜ `avoid`（保持距离）｜ `fear`（单方面怕，`a` 怕 `b`）｜ `ignore`（默认，可不写）
- **有向性**：`bond` / `chase` / `avoid` 视为无向，`fear` 是有向的（`a` 怕 `b`）
- `weight` 0-1，触发概率与反应强度
- 未列出的两只 = `ignore`

## 版本兼容
`schema` 字段是唯一的兼容开关。渲染器遇到不认识的 `schema` 值应拒绝加载该只并在日志里说明，不得崩溃、不得影响其他宠物。
