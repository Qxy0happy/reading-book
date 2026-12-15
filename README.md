# 考研英语阅读本

[![CI](https://github.com/Qxy0happy/reading-book/actions/workflows/ci.yml/badge.svg)](https://github.com/Qxy0happy/reading-book/actions/workflows/ci.yml)
[![Release](https://github.com/Qxy0happy/reading-book/actions/workflows/release.yml/badge.svg)](https://github.com/Qxy0happy/reading-book/actions/workflows/release.yml)

把考研英语一历年真题的阅读文章与资料译文整理成可离线阅读的 Flutter 应用（Android + Linux）。

当前仓库包含 **2004–2025 年 Part A 共 88 篇的真实英文正文、中文篇目标题、资料译文，以及每篇 5 道选择题、答案与资料解析**；Part B/C 仍在实施中。应用内另有「冲刺方法」栏目，收录王无术考研英语五个主题的方法笔记与决策向导。

<img src="docs/screenshots/library.png" alt="Android 目录页：2004–2025 年 Part A" width="360">

<img src="docs/screenshots/reader.png" alt="Android 阅读页：2024 Text 1 真实正文" width="360">

## 内容与版权

- `app/assets/content.sqlite` 包含 2004–2025 年 Part A 共 88 篇的中文篇目标题、英文正文、段落译文、句译文，以及 440 道题目、答案与资料解析。
- `app/assets/content.sqlite` 同时包含「冲刺方法」栏目五个模块的方法正文、速查/术语/技法与决策向导；来源为 `.agents/skills/wangwushu-kaoyan-*`，应用内保留作者与视频来源说明。
- 英文原文来自 Financial Times，中文译文来自黄皮书；版权归原权利人所有。仓库仅为个人学习与研究用途收录，不构成再分发许可。
- **代码**采用 MIT；**内容**不适用 MIT，详见 [COPYRIGHT.md](COPYRIGHT.md)。
- 权利人如希望移除内容，请通过 GitHub Issue 联系维护者。

## 目录

```
app/         Flutter 应用（Android + Linux）
pipeline/    Python + uv 内容流水线
content/     本地生成的内容库（不提交）
docs/        截图与说明
.github/     CI 与 Release workflow
```

## 构建应用

```bash
cd app
flutter pub get
flutter analyze
flutter test
flutter build linux --release
./build/linux/x64/release/bundle/readingbook
```

端到端冒烟测试（Linux 桌面；使用临时进度库，不会改动本机阅读数据）：

```bash
cd app
flutter test integration_test/question_flow_test.dart -d linux
```

Android：

```bash
cd app
flutter build apk --release --split-per-abi
```

Android 构建需要 JDK 21。Gradle 默认使用 `JAVA_HOME`；也可以在本机 `~/.gradle/gradle.properties` 中设置：

```properties
org.gradle.java.home=/path/to/jdk-21
```

Release 签名：`app/android/key.properties` 与 `app/android/app/readingbook-release.jks` 已提交到仓库，供 CI 与本机构建共用。该密钥是公开的，不是秘密（应用与更新机制本身开源，见 [ADR 0004](docs/adr/0004-android-app-update-and-public-release-key.md)）；请勿把它复用到其他应用或分支。未配置这两个文件时 Gradle 会回退到 debug 签名，但 Release workflow 会直接失败。

## 内容流水线

```bash
cd pipeline
uv sync --locked
uv run pytest
uv run readingbook-build          # 默认构建原创示例，不覆盖 app/assets/content.sqlite
uv run readingbook-validate
```

- 默认 manifest 是 `config/manifest.sample.yaml`，源文件是 `config/sample-source.md`，用于开发与测试；生成到 `content/content.sqlite`。
- 需要把构建结果复制到应用资源时，显式传入 `--app-assets ../app/assets/content.sqlite`。
- `config/manifest.yaml` 指向本地真实资料路径，供已购买资料的用户自行扩展；它通过 `titles: passage-titles.yaml` 引用篇目标题注册表。构建会校验 key 覆盖、空标题与占位符，新增篇目时必须同步补标题。
- `config/passage-titles.yaml` 是 88 篇的篇目标题注册表，记录每条标题的来源（解析区标题、来源行括号或按正文生成）。
- 流水线已实现 2004–2023 精讲册与 2024–2025 精编版的 Part A 正文抽取；Part B/C 仍在实施中。
- 题目与解析在构建期解析：题目/答案 2004–2023 取「真题及答案速查」，2024–2025 取黄皮书精编版；解析优先逐题细解，缺失回退黄皮书。内容库 schema v2 新增 `question` 与 `question_option`，每篇 5 题、每题 4 个选项；缺题篇目不显示入口。
- 方法内容在构建期从 `.agents/skills/wangwushu-kaoyan-*` 写入 `config/methods.yaml` 声明的 `method_module`、`method_document`、`decision_wizard`、`wizard_option`（schema v3）；构建时剥离 agent 专用脚手架，保留正文、范围与限制、作者与视频来源。

## 发布

推送 `v*` tag 会触发 `.github/workflows/release.yml`，构建并发布：

- `reading-book-android-arm64-v8a.apk`
- `reading-book-linux-amd64-<version>.tar.gz`
- `update.json`：Android 应用更新清单，App 从 `releases/latest/download/update.json` 读取
- `SHA256SUMS`

也可以在 Actions 页面手动触发 Release workflow 并填写 tag。Linux 产物解压后运行 `bundle/readingbook`。

`update.json` 的 `versionCode` 由 CI 从构建出的 APK 读取；arm64 split 会在 build number 上自动加 2000（例如 CI run 6 → 2006），不能直接用 `github.run_number` 写清单。

## 应用更新（Android）

设置页「关于与更新」可手动检查并安装新版本。流程：读取 `update.json` → 比较 `versionCode` → 下载 APK → 校验 SHA-256、包名、版本与签名 → 调起系统安装器。只支持 Android arm64；Linux 不显示更新入口。

**v0.2.0 → v0.3.0 的一次性迁移**：v0.2.0 的 APK 由 CI 临时 debug 证书签名，私钥已丢失；v0.3.0 改用仓库内的固定 release keystore。两者签名不同，Android 不允许覆盖安装，因此首次需要卸载旧版再安装 v0.3.0。卸载会清空阅读进度、生词与 API 配置；此后同一 keystore 的更新可原地覆盖并保留数据。

## AI 语境释义（BYOK）

阅读页选中 1–5 个英文词并点「解释」，应用会结合所在句与句译文生成中文语境释义，可加入生词本；同一篇目、同一句、同一标准化查询词再次打开直接复用释义缓存，生词在正文对应出现处显示浅色虚线下划线。生词本支持搜索、按篇目筛选与已掌握状态。

API 方案可保存多套并随时切换（Base URL、API Key、模型、思考强度）。API Key 只写入系统安全存储（Android Keystore / Linux libsecret），不进入阅读进度库。生成释义时，查询词、所在句、所在段落与该句译文会发送到用户配置的端点；阅读内容本身仍完全离线。

## 题目与讲题（BYOK）

阅读页右上角的「题目」按钮进入当前篇目的题目页；每题查看答案后显示正确选项、答案字母与来自资料的解析。题目页只读，不记录作答状态，也不提供选词查词与译文开关。

查看答案后可针对该题发起「问 AI」多轮对话。提示词固定为「篇目原文（段落编号）→ 当前题目/选项/答案 → 资料解析 → 回答要求」，原文放在最前以复用前缀缓存；回答使用纯文本。对话按题保存在本地进度库，重进可继续，也可在聊天页清空。讲题对话与语境释义共用同一套 API 方案与 Key；发送时会带上该篇原文、当前题目、答案与资料解析。

## 冲刺方法（王无术视频笔记）

目录页右上角「冲刺方法」进入「学习路线」：上半按「你现在卡在哪」分流，下半按备考顺序（规划 → 词汇 → 阅读 → 完形 → 写作）列出五个方法模块；完形与写作当前只有方法，没有真题练习内容。

每个方法模块包含作者王无术与来源视频说明、核心框架、章节、速查/术语/技法，以及一个单屏「决策向导」：选择最接近当前情况的一项，立即给出下一步建议；不判分、不保存结果。阅读页右上角「更多」菜单收纳「阅读方法」与「设置」；题目页「阅读方法」直达阅读决策向导；生词本「背词方法」打开词汇模块。

方法正文在构建期从 `.agents/skills/wangwushu-kaoyan-*` 读取，剥离 agent 专用说明后写入 `content.sqlite` schema v3；决策向导定义在 `pipeline/config/methods.yaml`。

## 技术栈

- Flutter 3.50.1 / Dart 3.14
- drift + sqlite3 + path_provider（内容库 v3、进度库 v3）
- package_info_plus + crypto + url_launcher（Android 应用更新）
- flutter_markdown_plus（方法正文 Markdown 渲染）
- Python 3.14 + uv + PyYAML
- Source Serif 4 + Noto Serif SC（SIL Open Font License 1.1）

## 许可证

代码采用 [MIT License](LICENSE)。字体采用 SIL Open Font License 1.1，许可证文本见 `app/assets/fonts/*-OFL.txt`。阅读内容的版权与使用边界见 [COPYRIGHT.md](COPYRIGHT.md)。
