# RELATIONS · petsdesk

## 出向依赖

| 依赖 | 用途 | 性质 |
|---|---|---|
| macOS AppKit / Core Animation | 窗口、显示器、输入与 2D 渲染 | MVP 系统运行依赖 |
| 家庭包 | 宠物素材、默认行为档案和定向关系 | 本地内容依赖，契约见 `SPEC.md` |
| 外部图像或人工制作工具 | 制作 Maxwell 或朋友的合规素材 | 构建期工具，不限定供应商，不进入 app 运行时 |

MVP 运行时不依赖服务器、云模型、数据库或第三方网络服务。

## 可选后续依赖

- Apple Foundation Models：只作为未来设备端 LLM 场景导演的候选，不得成为基础行为依赖。
- watchOS 配套 app：只用于未来 Apple Watch 离席检测研究。
- ScreenSaver framework：只用于未来自定义宠物屏保研究。

以上都不进入 MVP。

## 入向

- Maxwell 的九宠家庭包使用 petsdesk 运行。
- 朋友制作的合规家庭包可以通过本地导入使用。
- 当前没有其他项目依赖 petsdesk 的代码或接口。

## 共享底座

无。petsdesk 是纯本地 macOS app，不使用共享服务器、域名、数据库或反向代理。

## 内容所有权

- 核心代码与家庭包分离。
- Maxwell 的照片、立绘与档案可以随其家庭包公开。
- 朋友导入的家庭包归各自所有，不要求上传到任何服务。
