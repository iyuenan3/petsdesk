# DEPLOYMENT · petsdesk

> — **N/A · 纯本地 macOS app，无服务端、无域名、无网络。**

## 现状
pre-code。尚未产出任何可运行产物。

## 计划形态
- **产物**：一个 `.app`，本机 `Xcode` / `swift build` 构建，拖进 `/Applications` 或直接从构建目录跑。
- **目标机器**：Maxwell-MBP（本机，当前 macOS 26.5.2）+ Yuenan-MBP（工作机），均 macOS。**最低支持 macOS 14.0**（`NSView.displayLink` 的下限，见 ADR-011）。
- **签名**：自签或不签名，本机 `xattr -d com.apple.quarantine` 放行即可。**不做公证、不上架**（Non-Goal：不对外分发）。
- **自启**：v4 才考虑（`SMAppService` 注册登录项）。
- **无服务端 / 无域名 / 无数据库 / 无反代 / 无备份需求**：所有状态都是本地文件（`pets/` 是内容，配置走 `UserDefaults`）。

## 运维约束
- 唯一需要长期盯的指标是 **idle 功耗**。每次 release 实测一次，数字写进 CHANGELOG（见 ARCHITECTURE「功耗」段，这是硬性验收项）：
  ```bash
  sudo powermetrics --samplers tasks --show-process-energy   # 必须 root，否则直接报 must be invoked as the superuser
  ```
- 用户数据 = 宠物包 + 两张表（性格 / 关系），都在 repo 里，随 git 走，无额外备份需求。**原始参考照片不在 repo 里**（gitignore），需要单独留档在相册 / iCloud。

## 凭证
无。本项目不持有任何 key / token / secret。
