<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/hero-dark.png">
    <img src="docs/readme/hero.png" alt="iNod：非官方 NodeSeek 客户端，支持 iPhone、iPad 和 Mac" width="100%">
  </picture>
</p>

<p align="center">
  <a href="https://appdrop.app/d/uikx2q7ahi"><picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/btn-ios-dark.png">
    <img src="docs/readme/btn-ios-light.png" alt="通过 AppDrop 在 iPhone / iPad 安装" width="300">
  </picture></a>
  <a href="https://github.com/chentyke/iNod/releases"><picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/btn-mac-dark.png">
    <img src="docs/readme/btn-mac-light.png" alt="从 GitHub Releases 下载 Mac 版 DMG" width="300">
  </picture></a>
</p>

<p align="center">
  <a href="#功能对照"><picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/btn-feat-dark.png">
    <img src="docs/readme/btn-feat-light.png" alt="功能对照" width="172">
  </picture></a>
  <a href="CONTRIBUTING.md"><picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/btn-contrib-dark.png">
    <img src="docs/readme/btn-contrib-light.png" alt="参与贡献" width="172">
  </picture></a>
  <a href="Sources/NodeSeekClient/Website"><picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/btn-api-dark.png">
    <img src="docs/readme/btn-api-light.png" alt="接口记录" width="172">
  </picture></a>
</p>

<p align="center">
  <a href="https://github.com/chentyke/iNod/releases/latest"><img alt="最新版本" src="https://img.shields.io/github/v/release/chentyke/iNod?style=flat-square&label=%E7%89%88%E6%9C%AC&color=2b8a5c"></a>
  <img alt="iOS / iPadOS / macOS 26+" src="https://img.shields.io/badge/iOS%20%2F%20iPadOS%20%2F%20macOS-26%2B-1d6b46?style=flat-square&logo=apple&logoColor=white">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-f05138?style=flat-square&logo=swift&logoColor=white">
  <a href="LICENSE"><img alt="MIT 许可证" src="https://img.shields.io/badge/%E8%AE%B8%E5%8F%AF%E8%AF%81-MIT-5a625d?style=flat-square"></a>
</p>

<br>

**iNod** 是非官方 NodeSeek 客户端，可在 iPhone、iPad 和 Mac 上读帖、回复和收发私信。

需要 iOS 26、iPadOS 26 或 macOS 26 及更新版本。

> [!TIP]
> iPhone / iPad 首次安装需要连接 AppDrop VPN，并用自己的 Apple 账号签名。Mac 版的历史版本也在 [Releases](https://github.com/chentyke/iNod/releases) 里。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/readme/features-dark.png">
    <img src="docs/readme/features.png" alt="读帖与回复、私信、我的、社区工具和网络检测五个页面" width="100%">
  </picture>
</p>

## 功能对照

<table>
  <tr>
    <td width="33%" valign="top">
      <img src="docs/readme/icon-read.png" width="44" alt=""><br>
      <b>读帖</b><br>
      <sub>原生正文与评论，引用、表格、代码块、表情和图片都按原生排版。</sub>
    </td>
    <td width="33%" valign="top">
      <img src="docs/readme/icon-post.png" width="44" alt=""><br>
      <b>互动与发帖</b><br>
      <sub>收藏、点赞、投喂鸡腿、发帖和投票，草稿按账号保存在本机。</sub>
    </td>
    <td width="33%" valign="top">
      <img src="docs/readme/icon-bell.png" width="44" alt=""><br>
      <b>账号与消息</b><br>
      <sub>通知、私信、签到、鸡腿与星尘明细，以及完整的账号设置。</sub>
    </td>
  </tr>
  <tr>
    <td width="33%" valign="top">
      <img src="docs/readme/icon-tools.png" width="44" alt=""><br>
      <b>社区工具</b><br>
      <sub>推荐阅读、抽奖、查找用户、管理记录和邀请。</sub>
    </td>
    <td width="33%" valign="top">
      <img src="docs/readme/icon-dish.png" width="44" alt=""><br>
      <b>网络检测</b><br>
      <sub>测速、IP 类型、回程线路和流媒体，失败的项目可以单独重试。</sub>
    </td>
    <td width="33%" valign="top">
      <img src="docs/readme/icon-devices.png" width="44" alt=""><br>
      <b>iPad 与 Mac</b><br>
      <sub>iPad 双栏阅读，Mac 内容居中，支持快捷键和深色模式。</sub>
    </td>
  </tr>
</table>

## <img src="docs/readme/icon-shield.png" width="30" align="top" alt=""> 使用限制

注册、身份验证和部分账号授权需要打开官网。遇到复杂排版或外站内容，可以在帖子菜单中选择「在官网查看」。草稿只保存在当前设备。

## <img src="docs/readme/icon-code.png" width="30" align="top" alt=""> 参与开发

[贡献指南](CONTRIBUTING.md)　[自动检查](.github/workflows/ci.yml)　[官网请求测试](Tests/NodeSeekClientTests/WebsiteRequestsTests.swift)

<br>

<p align="center">
  <img src="docs/readme/icon-app.png" width="54" alt="iNod 图标"><br>
  <sub>使用 <a href="LICENSE">MIT 许可证</a>。与 NodeSeek 官方无关。截图使用测试数据。</sub>
</p>
