# API Key 只存系统安全存储，Base URL 仅允许 HTTPS

API Key 通过 `flutter_secure_storage` 存入 Android Keystore / Linux libsecret；安全存储不可用时阻止保存，不降级为明文。Base URL 首版仅允许 HTTPS；Android 主 manifest 增加 `INTERNET` 权限，Linux 构建与发布补齐 libsecret/jsoncpp 依赖。查询会把查询词、所在段落与该句译文发送到用户配置的端点，API 设置页对此做一次性说明。

## Considered Options

- 允许 HTTP 中转站：方便自建端点，但需要放宽 Android cleartext，削弱全局网络安全。
- 安全存储不可用时明文保存：违背「使用系统安全存储加密保存」的要求。
