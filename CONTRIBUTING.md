# 参与 iNod 开发

提交 [问题报告](.github/ISSUE_TEMPLATE/bug-report.yml) 或 [功能建议](.github/ISSUE_TEMPLATE/feature-request.yml) 前，请先搜索已有 Issue。公开截图和日志前，遮住账号、私信、验证码和密钥。

## 本机运行

用 Xcode 打开 `NodeSeek.xcodeproj`，选择 `NodeSeek` 和模拟器或 **My Mac (Mac Catalyst)**。按 `⌘R` 运行，按 `⌘U` 测试。真机运行需要在 **Signing & Capabilities** 选择自己的开发者团队。Mac 界面测试会使用鼠标和键盘。

[自动检查](.github/workflows/ci.yml)　[图标原稿](Artwork/InkIcons)　[图标生成与预览工具](scripts/icons/manage.py)

## 贡献改动

从 `main` 开分支，每次 PR 解决一个问题。涉及真实登录、验证码或向官网提交内容时，写明实际检查过的步骤和结果。上传前确认改前和改后展示的是同一个场景。

[贡献者名单](NodeSeek/Features/Account/Contributors/contributors.json)使用 NodeSeek 用户名，改名后请同步更新。

## 发布版本

在 Xcode 更新 App 版本，合入 `main` 后手动运行 [Package Release](.github/workflows/release.yml)。只想取安装包时取消勾选 **Create a GitHub Release draft**。正式发布前检查附件和发布说明，再点 **Publish release**。

Mac 自动更新依赖同一把 Ed25519 签名密钥。首次启用时用 [签名工具](scripts/sign-mac-update.swift) 的 `generate-key` 生成，安全备份后存入仓库的 Actions Secret `MAC_UPDATE_PRIVATE_KEY`。
