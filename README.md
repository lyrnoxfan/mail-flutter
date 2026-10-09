# Cloud Mail 安卓客户端 (Flutter)

mail.lyrnox.com 的原生 Flutter 客户端，调用站点 `/api` 接口。

## 功能 (v1.0.0)
- 邮箱+密码登录（token 存安全存储）
- 收件箱 / 发件箱 / 星标 / 全部邮件（管理员）
- 多邮箱账号切换
- 邮件详情（HTML 渲染）、验证码高亮显示、附件查看下载
- 写邮件发送、标星、删除、标记已读
- 下拉刷新 + 无限滚动

## 构建
- 本地：`flutter build apk --debug`（需 Flutter 3.38+，签名用 `~/workspace/apk-build/lyrnox-debug.keystore`）
- CI：push 到 main 自动构建，产物在 Actions Artifacts（签名用仓库 Secret `KEYSTORE_BASE64` 解码的同一 keystore，可与本地构建覆盖安装）

## 仓库
私有仓库 https://github.com/xxxooooxxx/mail-flutter
