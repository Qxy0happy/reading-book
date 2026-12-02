# Android 应用更新使用静态清单与公开的固定 release keystore

Android 应用在设置页手动检查 GitHub Releases 的 `update.json`，下载 arm64 APK，校验 SHA-256、包名、版本与签名后交给系统安装器。为了让 CI 与本机构建能够互相覆盖安装，release keystore 与 `key.properties` 直接提交到公开仓库：密钥不是秘密，签名只提供稳定的更新身份，信任边界是 GitHub 仓库本身。内容库仍随安装包发布，不做独立内容更新；Linux 不提供更新入口。

## Considered Options

- GitHub API `releases/latest` + tag 约定 versionCode：需要额外解析 tag，且 arm64 split APK 的 versionCode 带 1000×ABI 偏移，容易与清单不一致；静态清单直接记录构建出的 APK 的最终 versionCode。
- keystore 放 GitHub Secrets 并离线备份：更符合常规安全实践，但个人项目不需要该级别保密，且 secrets 丢失后无法恢复；公开提交更简单、可复现。
- 内容包独立更新：内容库 schema 与 App 强绑定，独立更新会引入跨版本兼容矩阵；当前内容仍随安装包发布。
- 仅跳浏览器或依赖 Obtainium：不解决跨签名覆盖安装，也无法在应用内完成清单、哈希与签名预检。

## Consequences

- v0.3.0 首次需要卸载旧的 debug 签名版本，进度、生词与 API 配置会清空；之后同一 keystore 的更新可原地覆盖并保留数据。
- 任何人可用公开 keystore 签名同包名 APK；应用内签名预检只能保证安装包与当前安装一致，不能防仓库被篡改。对个人与小范围使用可接受。
- 仅发布 arm64 APK；不做镜像、后台检查与进度导出。
