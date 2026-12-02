# HioBuy Store App

![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-2563EB?style=flat-square)
![Flutter 3.47.9](https://img.shields.io/badge/Flutter-3.47.9-02569B?style=flat-square&logo=flutter&logoColor=white)
![iOS 15+](https://img.shields.io/badge/iOS-15%2B-000000?style=flat-square&logo=apple&logoColor=white)
![Android 8+](https://img.shields.io/badge/Android-8%2B-3DDC84?style=flat-square&logo=android&logoColor=white)

[English](README.md) | 简体中文

**开源的 iOS / Android 跨境代购集运 App，可以直接改成你自己品牌的 App 上架。**

这是 [HioBuy Store](https://github.com/hiobuy/open-source-store) 的原生移动客户端。你的海外客户可以用自己的语言和币种逛淘宝、1688、微店并下单付款，商品到达中国仓库后再合箱、发往海外。Fork 本仓库，换上你自己的名称、Logo 和服务器地址，就能以你自己的名义发布到 App Store 和 Google Play。

> **需要配套后端。** 本 App 只是面向客户的前端。商品、价格、订单、支付和物流都来自你自己部署的 [HioBuy Store](https://github.com/hiobuy/open-source-store) 服务端（运行在 Cloudflare Workers 上）。在部署之前，可以先连公共演示服务器体验。

## 截图

| 首页 | 搜索 | 商品详情 | 购物车 |
| :---: | :---: | :---: | :---: |
| <img src="docs/screenshots/home.jpg" width="200" alt="首页"> | <img src="docs/screenshots/search.jpg" width="200" alt="搜索结果"> | <img src="docs/screenshots/product.jpg" width="200" alt="商品详情"> | <img src="docs/screenshots/cart.jpg" width="200" alt="购物车"> |

## 客户能用它做什么

- **逛中国电商平台**：按关键词、粘贴商品链接或拍照搜索淘宝、1688、微店；按分类浏览；查看商品图片、规格，以及换算成客户币种的价格。
- **一站式下单**：多个店铺共用一个购物车，支持收藏和浏览记录；搜不到的商品可以用"代买"（Fill & Buy）；采购订单从付款到入库全程可查。
- **集运到全球**：获得专属的中国仓库收货地址，查看已入库包裹，合并成一票发货，估算国际运费并在线支付。
- **账户管理**：钱包（Stripe 和银行转账充值）、收货地址、站内消息、帮助中心；支持 12 种语言（含从右往左排版的阿拉伯语），可切换币种。

价格、运费报价和支付金额都由你的服务端计算，App 本身不决定客户付多少钱。

## 10 分钟跑起来

需要一台 Mac（开发 iOS 必须用 Mac；只做 Android 的话 Windows / Linux 也可以），并安装：

1. [Git](https://git-scm.com/)
2. [FVM](https://fvm.app/documentation/getting-started/installation)：自动安装本项目指定版本的 Flutter，不需要你自己装 Flutter。
3. [Xcode](https://developer.apple.com/xcode/)（iPhone 模拟器）和 / 或 [Android Studio](https://developer.android.com/studio)（Android 模拟器）。

然后在终端里执行：

```sh
git clone https://github.com/hiobuy/storefront-app.git
cd storefront-app

fvm use                             # 下载并启用项目指定的 Flutter 版本
fvm flutter pub get                 # 下载依赖包
OPENAPI_OFFLINE=1 tool/gen_api.sh   # 生成 API 客户端代码（clone 之后执行一次即可）

# 先打开 iPhone 模拟器或 Android 模拟器，然后：
fvm flutter run --dart-define=ENV=prod
```

`ENV=prod` 会让 App 连接公共演示商城，不用自己搭服务器就能体验。如果提示缺少什么环境，运行 `fvm flutter doctor` 查看。

如果要连你本机运行的服务端：在 [HioBuy Store](https://github.com/hiobuy/open-source-store) 仓库里执行 `npm run dev:api` 启动 API，然后运行 `fvm flutter run`（不带 `ENV` 参数）。

## 改成你自己的 App

上架前通常需要改的内容都集中在下面几处：

| 内容 | 位置 |
| --- | --- |
| 服务器地址 | `lib/app/env.dart`：把 `prod` 那一项的 `apiBaseUrl` 和 `siteOrigin` 改成你的商城域名（必须是 `https://`） |
| App 名称 | `ios/Runner/Info.plist`（`CFBundleDisplayName`、`CFBundleName`）、`android/app/src/main/AndroidManifest.xml`（`android:label`），以及 `lib/app/env.dart` 中的 `defaultAppName` |
| Bundle ID / Application ID | Android：`android/app/build.gradle.kts` 中的 `com.hiobuy.app`（`namespace`、`applicationId`）和 `MainActivity.kt` 所在的包目录。iOS：`ios/Runner.xcodeproj` 中的 `com.yunliantiao.jiyunAppClient`（或 Xcode → Runner → Signing & Capabilities）。必须换成你自己的唯一 ID |
| App 图标和启动页 | 替换 `tool/brand/` 里的图片，然后依次运行 `fvm dart pub global activate flutter_launcher_icons`、`fvm dart pub global run flutter_launcher_icons` 和 `fvm dart run flutter_native_splash:create` |
| App 内的 Logo | `assets/brand/` |
| 主题颜色 | `lib/core/theme/app_colors.dart`（品牌橙色是 `#FF6A00`） |
| 文案和翻译 | `assets/l10n/<语言>.json` |

如果你的服务端在登录时启用了 Cloudflare Turnstile，它的 site key 需要允许你的 `siteOrigin` 域名，详见[登录页与 Turnstile](docs/development.md#sign-in-screens-and-turnstile)。

## 文档

- [开发指南](docs/development.md)（英文）：环境切换、API 客户端生成、测试、翻译、CI 和登录相关细节。
- [AGENTS.md](AGENTS.md)：给 AI 编程助手的项目规则。
- [HioBuy Store](https://github.com/hiobuy/open-source-store)：服务端、网站和管理后台。

## 参与贡献

欢迎提交 Issue 和 Pull Request。提交 PR 前请先跑一遍和 CI 相同的检查：

```sh
fvm dart format --output=none --set-exit-if-changed lib test tool
fvm flutter analyze
fvm dart run tool/check_l10n.dart
fvm flutter test
```

## 许可证

[Apache License 2.0](LICENSE)。
