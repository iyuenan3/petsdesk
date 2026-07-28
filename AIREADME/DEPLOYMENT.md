# DEPLOYMENT · petsdesk

> 纯本地 macOS app。无服务端、域名、数据库或在线账号。

## 现状

已有可构建、可启动的 SwiftPM 技术原型，尚未打包为可分发的 `.app`。

- 公开仓库：`https://github.com/iyuenan3/petsdesk`
- 默认分支：`main`
- 本地 `main` 跟踪 `origin/main`
- 开发分支：`codex/overnight-foundation`

## 计划产物

- `petsdesk.app`：核心运行程序。
- `*.petsdesk-family`：可独立导入、更新和备份的家庭包。

MVP 不包含屏保模块、watchOS app 或音效资源。

## 目标环境

- 首要设备：Maxwell 的 MacBook。
- 支持 MacBook 内屏与外接显示器共同使用。
- Swift package 最低版本当前为 macOS 14。

## 本地目录

当前已经使用：

```text
~/Library/Application Support/petsdesk/
  overrides.json
```

- `overrides.json`：生命阶段、性格、偏好与定向关系的本地覆盖。
- 闲置阈值当前写入 `UserDefaults`。
- 家庭包图形化导入尚未实现，开发时用 `PETSDESK_HOUSEHOLD` 指向包目录。
- `PETSDESK_OVERRIDES` 可以覆盖默认本地档案路径。
- `PETSDESK_TEST_ACTIVITY`、`PETSDESK_TEST_START_HIDDEN`、`PETSDESK_DEBUG_PERFORMANCE` 和 `PETSDESK_DEBUG_LIFECYCLE` 只用于本地回归，不应写入用户启动项。

家庭包复制、当前家庭选择、诊断日志和图形化设置的目录在实现时继续回写本文件。

## 构建与安装

- 使用 Xcode 26.6 工具链和 Swift Package Manager 构建。
- MVP 可直接从构建目录运行，或拖入 `/Applications`。
- GitHub 公开仓不以 Mac App Store、公证或自动更新为 MVP 目标。
- 签名与分发方式在首次可运行构建后决定。

当前开发命令：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift run petsdesk
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift run petsdesk-validate <家庭包目录>
```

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

2026-07-28 占位角色基线：用户活跃约 4.1% CPU / 21 MB，闲置自由活动约 5.5% / 20 至 21 MB，全员隐藏约 0.35% / 18 MB。`top` 相对 `POWER` 短采样约为 3.5、5.9 和隐藏中位数 0.1。正式动画接入后重跑，不能把占位结果外推为最终版本功耗。

## 凭证

MVP 无 key、token 或 secret。
