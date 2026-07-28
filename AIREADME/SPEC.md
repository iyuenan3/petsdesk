# SPEC · petsdesk 家庭包格式 v1（draft）

> ⚑ 已有解析器、校验器和自动化测试，仍需用 Maxwell 家正式九宠包验证后定稿。
> 家庭包是内容作者与 petsdesk 运行时之间的唯一契约；字段变更必须同步本文件并追加 ADR。

## 目标

- 一个家庭包承载同一家庭的多只宠物、默认行为档案和定向关系。
- 核心代码不认识任何具体宠物。
- 素材与行为数据分离，宠物长大、变老或关系改变时不需要重做图片。
- 朋友只需提供符合本契约的素材，不需要修改 app。

## 目录布局

```text
households/
  <household-id>.petsdesk-family/
    household.json
    relations.json
    pets/
      <pet-id>/
        pet.json
        behavior.json
        portrait.png
        canonical/
          front.png
          side.png
          back.png
        frames/
          idle_00.png
          walk_00.png
          sleep_00.png
          held_00.png
          edge-peek_00.png
        layers/
          body.png
          tail.png
          eye-open.png
          eye-closed.png
```

- `household-id` 与 `pet-id` 使用稳定的小写英文 slug。
- `canonical/` 是可选的生产源素材，不参与运行时渲染，但建议随家庭包保留。
- `layers/` 可选；没有分层素材时使用逐帧动画。
- MVP 不定义音效目录。音效契约在下一版本单独追加。

## household.json

```json
{
  "schema": 1,
  "id": "maxwell-home",
  "name": "Maxwell 家",
  "pets": [
    { "id": "xiaohua", "path": "pets/xiaohua" },
    { "id": "damao", "path": "pets/damao" }
  ],
  "defaults": {
    "userInactiveDelaySeconds": 300
  }
}
```

约定：

- `pets[].id` 必须与对应 `pet.json` 的 `id` 及目录名一致。
- 同一家庭包内 `pet-id` 不得重复。
- `defaults` 只提供初始值，用户本地设置优先。
- 包内路径必须是相对家庭包根目录的安全路径，不得越过包根目录。

## pet.json

`pet.json` 描述身份、图像几何、动画与素材能力，不存放易变化的性格。

```json
{
  "schema": 1,
  "id": "xiaohua",
  "name": "小花",
  "species": "cat",
  "art": {
    "style": "house-style-id",
    "canvas": [480, 480],
    "baseHeight": 120,
    "feetAnchor": [240, 452],
    "defaultFacing": "right"
  },
  "capabilities": [
    "walk",
    "sleep",
    "held",
    "fall",
    "land",
    "edge-peek",
    "petting-response",
    "groom",
    "chase-light"
  ],
  "animations": {
    "idle": {
      "frames": ["idle_00", "idle_01"],
      "fps": 4,
      "loop": true
    },
    "walk": {
      "frames": ["walk_00", "walk_01", "walk_02", "walk_03"],
      "fps": 8,
      "loop": true,
      "speed": 40
    },
    "sleep": {
      "frames": ["sleep_00", "sleep_01"],
      "fps": 1,
      "loop": true
    },
    "held": {
      "frames": ["held_00"],
      "loop": true
    },
    "edge-peek": {
      "frames": ["edge-peek_00", "edge-peek_01"],
      "fps": 2,
      "loop": true
    }
  },
  "layers": {
    "body": "layers/body.png",
    "tail": {
      "src": "layers/tail.png",
      "pivot": [140, 300]
    },
    "eyes": {
      "open": "layers/eye-open.png",
      "closed": "layers/eye-closed.png"
    }
  }
}
```

`animations[*].speed` 只用于会让宠物窗口位移的动作，单位为桌面点每秒（pt/s）。它表示素材按声明 `fps` 播放时的基准移动速度，而不是让行为系统自行改速。运行时可以用 `实际移动速度 / speed` 调整该动画的有效播放帧率，使支撑脚与窗口移动同步；未声明 `speed` 的动画固定按 `fps` 播放。非位移动作应省略 `speed`。

### 物种

MVP 支持：

- `cat`
- `dog`

物种只选择默认行为模板。个体行为必须允许 `behavior.json` 覆盖，不能假设所有猫或所有狗都喜欢同一件事。

### MVP 必备能力

每只宠物至少提供：

- `walk`
- `sleep`
- `held`
- `fall`
- `land`
- `edge-peek`
- `petting-response`

`idle` 是运行所需基础动画，不需要写入 `capabilities`。

其余能力可选，例如：

- `run`
- `groom`
- `swat`
- `pounce`
- `play-bow`
- `fetch`
- `chase-light`
- `chase-wand`
- `eat-treat`

行为系统只能选择素材实际声明并能解析的能力。缺少某能力时应使用物种模板定义的安全回退，不得崩溃。

## behavior.json

`behavior.json` 是可修改的个体档案。数值范围均为 `0...1`，缺省值由物种模板提供。

```json
{
  "schema": 1,
  "petId": "xiaohua",
  "lifeStage": "adult",
  "personality": {
    "activity": 0.3,
    "playfulness": 0.8,
    "sleepiness": 0.7,
    "sociability": 0.4,
    "humanAffinity": 0.9,
    "boldness": 0.2,
    "assertiveness": 0.3,
    "foodMotivation": 0.6,
    "curiosity": 0.7
  },
  "preferences": {
    "toys": {
      "laser": 0.9,
      "cat-wand": 0.7,
      "frisbee": 0.0,
      "treat": 0.5
    },
    "actions": {
      "sleep": 1.4,
      "groom": 1.2,
      "loaf": 1.8
    },
    "zones": ["bottom-left", "dock-right"]
  },
  "signatureActions": ["loaf", "watch-from-edge"]
}
```

### 生命阶段

- `juvenile`
- `young`
- `adult`
- `senior`

生命阶段只影响默认值。app 不得仅根据生日自动覆盖主人填写的性格。

### 性格字段

| 字段 | 含义 |
|---|---|
| `activity` | 主动移动频率 |
| `playfulness` | 选择玩耍与回应邀玩的倾向 |
| `sleepiness` | 睡眠频率与单次时长倾向 |
| `sociability` | 主动接近其他宠物的倾向 |
| `humanAffinity` | 靠近鼠标、回应撸和拖拽的倾向 |
| `boldness` | 面对突然动作或冲突时不逃跑的倾向 |
| `assertiveness` | 冲突时反击、驱赶而不是退让的倾向 |
| `foodMotivation` | 对零食与抢食的积极程度 |
| `curiosity` | 检查新物体、窗口和道具的倾向 |

高 `sleepiness` 与高 `playfulness` 可以同时存在，表示平时睡得多但醒来后玩得激烈。

## relations.json

所有关系均为定向关系。未列出的方向使用 `ignore`。

```json
{
  "schema": 1,
  "relations": [
    {
      "from": "xiaohua",
      "to": "dabai",
      "attitude": "fear",
      "strength": 0.9
    },
    {
      "from": "dabai",
      "to": "xiaohua",
      "attitude": "playmate",
      "strength": 0.6
    }
  ]
}
```

`attitude` 支持：

- `bonded`：主动靠近、贴贴、共同休息。
- `friendly`：愿意靠近并回应。
- `playmate`：主动邀请追逐或玩耍。
- `tolerate`：允许靠近，但不主动互动。
- `ignore`：对方不改变当前行为。
- `avoid`：保持距离，但不惊慌。
- `fear`：逃跑、躲藏或寻找安全位置。
- `confront`：接近、威吓、拍打或驱赶。
- `bully`：主动追赶、抢食或抢占位置。

`strength` 范围为 `0...1`。

同一 `from + to` 最多出现一条当前关系。需要表达复杂关系时，通过个体性格、动作偏好和运行时短期记忆共同调制，不在 v1 同时叠加多个关系标签。

## 图像规范

- 运行时图像使用带真实 alpha 通道的 PNG。
- 不接受把棋盘格、白底或其他背景烤进图像的伪透明素材。
- 同一宠物的动画帧共用画布尺寸与脚底锚点，播放时不得抖动。
- 位移动画必须在默认显示高度下检查支撑脚锁定；manifest 的 `speed` 应与一个完整循环的实际步幅相符，不能只凭观感填写。
- 缩略接触表不能替代原始分辨率局部检查。分层或骨骼素材至少检查头颈、四个腿根、尾根与毛发边缘，不能出现断层、重复肢体或遮挡补图外露。
- 可见身份区域应尽量来自同一连续源层。补齐遮挡像素的躯干不得替换已经批准的脸、头颈、背部或腹线；四肢与躯干的覆盖边界应位于真实关节上方并由毛皮过渡遮住，不能横切腹线或斜切可见腿面。
- 骨骼位移动作应能单独渲染每条四肢的原始分辨率慢放通道，检查腿宽、骨段长度、腕与跗关节、脚掌朝向；整体 alpha 连通和轮廓面积稳定不能证明局部没有融化或畸形。
- `canvas` 与 `feetAnchor` 使用 PNG 像素坐标，原点在画布左上角，x 向右，y 向下。
- 素材默认朝向由 `defaultFacing` 声明；运行时可以水平翻转。
- `baseHeight` 是包声明的默认显示高度，不锁死为全局固定值。
- 素材分辨率应支持在目标显示高度下清晰下采样。
- 抠图素材需要在深色与浅色背景上检查边缘，不得有明显白边或背景残留。

本契约不规定素材必须由哪个模型、工具或人工流程生成。

## 行为数据覆盖

运行时值按以下优先级合并：

1. 用户本地编辑值
2. 家庭包内 `behavior.json` 与 `relations.json`
3. 猫或狗的物种模板默认值

本地编辑不得修改图像素材。未来问卷和档案编辑器只写行为与关系覆盖。

### 本地覆盖文件

当前原型默认读取：

```text
~/Library/Application Support/petsdesk/overrides.json
```

开发时可以用 `PETSDESK_OVERRIDES` 指向其他文件。示例：

```json
{
  "schema": 1,
  "pets": [
    {
      "petId": "pet-01",
      "lifeStage": "senior",
      "personality": {
        "activity": 0.2,
        "sleepiness": 0.9
      },
      "preferences": {
        "toys": {
          "laser": 0.1
        },
        "zones": ["dock-right"]
      }
    }
  ],
  "relations": [
    {
      "from": "pet-01",
      "to": "pet-02",
      "attitude": "tolerate",
      "strength": 0.5
    }
  ]
}
```

规则：

- 只填写需要修改的宠物和字段。
- 个体字段按本地值覆盖家庭包值，未填写字段继续使用家庭包值。
- `toys` 与 `actions` 按 key 合并；`zones` 一旦提供则整体替换。
- 本地关系只替换相同 `from + to` 的方向，反方向不受影响。
- 需要删除某种关系影响时，写入 `ignore` 且 `strength` 为 `0`。
- 生命阶段只在用户明确修改时变化，不根据日期自动覆盖。

## 导入与校验

导入家庭包时必须校验：

- 家庭与宠物 schema
- ID 唯一性与引用完整性
- 路径安全
- 必备文件与必备能力
- 动画引用的帧是否存在
- 图像尺寸、alpha 与脚底锚点
- 关系引用的宠物是否存在
- 数值范围与枚举值

当前校验器已经覆盖 schema、ID、引用、路径、必备能力、动画、PNG 可解码性、真实 alpha、帧尺寸、性格数值和定向关系。图形化导入界面尚未实现，可以先使用：

```bash
swift run petsdesk-validate <家庭包目录>
```

运行时使用恢复式加载：单只宠物文件损坏时跳过该只并报告原因；家庭级清单、关系文件或路径不安全时拒绝整个包。命令行校验器使用严格加载，任意单宠错误都会返回失败，便于内容作者在交付前修完。任何坏包都不得导致 app 崩溃。

## 版本兼容

- `schema` 是兼容开关。
- 未知字段必须忽略，允许新版本素材被旧版本安全读取其已知部分。
- 不认识的 schema 主版本应拒绝对应文件并给出可读错误。
- 已导入家庭包的行为与关系未来允许更新，不要求重新生成素材。
