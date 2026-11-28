<div align="center">

# Cloud Mail 安卓客户端

**mail.lyrnox.com 的原生 Flutter 邮件客户端 —— 轻量、安全、随手可用。**

[![Platform](https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white)](https://github.com/lyrnoxfan/mail-flutter)
[![Flutter](https://img.shields.io/badge/flutter-3.38%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/dart-3.8%2B-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Version](https://img.shields.io/badge/version-1.1.5-blue)](https://github.com/lyrnoxfan/mail-flutter)

</div>

## 📖 简介

Cloud Mail 安卓客户端是 mail.lyrnox.com 的原生 Android 应用，使用 Flutter 构建，通过站点 `/api` 接口完成登录、收发邮件与账号管理。应用支持多邮箱账号切换、HTML 邮件渲染与附件查看，并提供收件箱、发件箱、星标与管理员「全部邮件」等视图，适配手机端的日常邮件处理场景。

## ✨ 功能特性

- **账号登录**：邮箱 + 密码登录，token 存储于系统安全存储（flutter_secure_storage），启动自动恢复登录态。
- **多账号切换**：同一账号下可管理并切换多个邮箱账号，当前账号选择本地持久化。
- **多视图收件**：收件箱、发件箱、星标邮件，以及需管理员权限的「全部邮件」。
- **邮件详情**：WebView 渲染 HTML 正文，自动适配图片与排版；验证码高亮显示，便于复制。
- **附件处理**：查看附件信息并通过链接下载，内嵌图片按站点规则修正地址。
- **写信发送**：支持多收件人、主题与正文，可在站点配置了自建发件通道时选择发送通道。
- **邮件操作**：标星 / 取消星标、删除、标记已读 / 未读，并在服务端确认后更新状态。
- **流畅列表**：下拉刷新 + 无限滚动分页，回到前台自动同步最新状态。

## 🧱 技术栈 / 架构

- **语言 / 框架**：Dart · Flutter（Material Design）
- **网络**：`http` 直连 `https://mail.lyrnox.com/api`，统一 `{code, message, data}` 响应封装与鉴权头处理
- **本地存储**：`flutter_secure_storage`（token / 邮箱）、`shared_preferences`（当前账号）
- **渲染与跳转**：`webview_flutter`（HTML 正文）、`url_launcher`（外链/附件）
- **辅助库**：`intl`（格式化）、`package_info_plus`（版本信息）
- **状态管理**：`ChangeNotifier` 全局会话（`session`）+ 轻量事件总线（`mailStore`）

## 🚀 快速开始 / 构建

> 环境要求：Flutter 3.38+（Dart SDK `^3.8.0`）、Android SDK、JDK 17。

```bash
# 1. 获取依赖
flutter pub get

# 2. 连接设备调试运行
flutter run

# 3. 构建调试 APK
flutter build apk --debug
# 产物：build/app/outputs/flutter-apk/app-debug.apk
```

- **签名**：构建使用仓库约定的固定 debug keystore（见 `android/app/build.gradle.kts`），以保证不同版本可覆盖安装；缺失时回退 Flutter 默认 debug 签名。
- **CI**：推送至 `main` 自动触发 `.github/workflows/build.yml` 构建 APK，产物上传至 Actions Artifacts；签名使用仓库 Secret `KEYSTORE_BASE64` 解码得到。

## 📂 目录结构

```text
mail-flutter/
├── lib/
│   ├── main.dart          # 应用入口与登录态路由
│   ├── api.dart           # MailApi：后端 /api 客户端
│   ├── models.dart        # 数据模型与时间/大小格式化
│   ├── session.dart       # 全局登录态与账号切换
│   ├── mail_store.dart    # 邮件状态事件总线
│   ├── html_render.dart   # 邮件正文 HTML 构建与渲染
│   ├── screens/           # 登录/首页/列表/详情/写信/我的
│   └── ui/theme.dart      # 主题与玻璃拟态组件
├── android/               # Android 工程（Kotlin / Gradle）
└── test/ · .github/       # 单元测试与 CI 构建工作流
```

## 📄 许可 / 致谢

- 本仓库当前未包含 `LICENSE` 文件，原 README 亦未声明开源许可证；代码版权归 **lyrnoxfan** 所有。
- 如需商用、二次分发或修改后再发布，请先联系作者获得授权。
- 本项目为 mail.lyrnox.com 的客户端实现，使用相关服务时请遵守站点条款；项目基于 Flutter 及其生态开源组件构建，在此致谢。
