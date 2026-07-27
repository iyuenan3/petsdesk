# RELATIONS · petsdesk

## 出向依赖（我用谁）

| 依赖 | 用途 | 性质 | 指向 |
|---|---|---|---|
| Codex + OpenAI GPT Image 系列 | **素材管线**：立绘生成、多状态帧派生。唯一的图源。v0 试片走 `gpt-image-1.5`（`gpt-image-2` 不支持透明背景），量产模型待试片定，见 ADR-012 | 构建期外部工具，**非运行时依赖** | Maxwell 的 Codex 账号 |
| macOS AppKit / Core Animation | 窗口、渲染、事件 | 系统框架 | 无 |
| `petslog` | 9 只的基础档案（名字、品种、生日、花色）可作**种子数据一次性复制** | **不做运行时耦合**，只 copy 一份静态 JSON | `../petslog/AIREADME/` |

> 运行时零第三方依赖，零网络。这是刻意的（见 CORE Non-Goals）。

## 入向（谁用我）
无。不被任何项目依赖，不对外提供接口。

## 共享底座
无。纯本地 app，不占用任何服务器 / 域名 / 反代 / 数据库。

## 素材来源
原始参考照片 = Maxwell 相册里 9 只的实拍照，落 `assets/reference/<pet-id>/`。
生成产物 = `pets/<pet-id>/`。两者都进 git，随项目公开（ADR-013）。
