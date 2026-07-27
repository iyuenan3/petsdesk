# DEPLOYMENT · petsdesk

> 纯本地 macOS app。无服务端、域名、数据库或在线账号。

## 现状

pre-code，尚未产出可运行 app。

- 公开仓库：`https://github.com/iyuenan3/petsdesk`
- 默认分支：`main`
- 本地 `main` 跟踪 `origin/main`

## 计划产物

- `petsdesk.app`：核心运行程序。
- `*.petsdesk-family`：可独立导入、更新和备份的家庭包。

MVP 不包含屏保模块、watchOS app 或音效资源。

## 目标环境

- 首要设备：Maxwell 的 MacBook。
- 支持 MacBook 内屏与外接显示器共同使用。
- 最低 macOS 版本在窗口和输入原型验证后定稿，当前候选为 macOS 14+。

## 本地目录

计划使用：

```text
~/Library/Application Support/petsdesk/
  households/
  profiles/
  settings/
  logs/
```

- `households/`：已导入家庭包的本地副本或引用。
- `profiles/`：未来问卷与编辑器产生的性格、偏好和关系覆盖。
- `settings/`：闲置阈值、快捷键、当前家庭和提醒设置。
- `logs/`：本地诊断日志，不上传。

实际目录结构在首个原型落地后以代码为准并回写本文件。

## 构建与安装

- 使用 Xcode 或 Swift 构建。
- MVP 可直接从构建目录运行，或拖入 `/Applications`。
- GitHub 公开仓不以 Mac App Store、公证或自动更新为 MVP 目标。
- 签名与分发方式在首次可运行构建后决定。

## 升级与回滚

- 核心 app 升级不得覆盖家庭包。
- 家庭包 schema 变更必须有明确兼容策略。
- 本地行为覆盖与素材分离，更新图片时保留性格和关系。
- 回滚 app 后，不认识的新 schema 应拒绝对应内容并给出错误，不得破坏原文件。

## 备份

- Maxwell 的源照片、canonical 素材和家庭包随 Git 保存。
- 朋友的家庭包由朋友自行备份。
- 未来本地档案编辑器需要提供导出家庭档案的能力，但不进入 MVP。

## 运维约束

- 不可见、锁屏、屏保或没有可用显示器时暂停不必要的渲染与行为计算。
- 每次里程碑在目标 MacBook 上记录九只同时活动与全部隐藏时的 CPU、GPU、内存和电量表现。
- 功耗结果写入 `CHANGELOG.md`，运行时事故写入 `MEMORY.md`。

## 凭证

MVP 无 key、token 或 secret。
