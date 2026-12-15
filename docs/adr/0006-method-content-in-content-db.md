# 冲刺方法内容与决策向导由构建期进入 content.sqlite

应用新增「冲刺方法」栏目：收录王无术考研英语五个方法模块（规划、词汇、阅读、完形、写作）的核心框架、章节、速查、术语、技法与单屏决策向导。方法正文与来源信息以 `.agents/skills/wangwushu-kaoyan-*` 为唯一来源，由 pipeline 剥离 agent 专用脚手架后写入 `content.sqlite` schema v3（`method_module`、`method_document`、`decision_wizard`、`wizard_option`）；五个决策向导的提示和选项结果定义在 `pipeline/config/methods.yaml`。应用启动校验 schema v3；正文用 `flutter_markdown_plus` 渲染；决策向导在一屏内选择情况并就地展示建议，不判分也不持久化。

入口布局：目录页 AppBar「冲刺方法」进入「学习路线」（问题分流 + 备考时间线）→ 方法模块页（作者与来源、核心框架、章节、速查/术语/技法、来源与范围）→ 文档页或决策向导；每个模块页顶部有「开始决策向导」。阅读页 AppBar 改用「更多」菜单收纳「阅读方法」与「设置」；题目页「阅读方法」直达阅读决策向导；生词本「背词方法」打开词汇模块页。完形与写作在应用内暂未收录真题练习，学习路线明确标注。

## Considered Options

- 方法内容放独立 assets 或转成 Dart 常量：选择进入 `content.sqlite` schema v3，与现有内容库共用构建、校验、版本和随安装包更新机制，避免 skill 文件与 app 内容漂移。
- 原文全量照搬：原文混有 agent 专用脚手架（`argument-hint`、「如何使用本技能」、主题索引、本机 `/tmp` 路径）。选择构建时剥离这些段落与注释，保留核心框架、章节、速查、术语、技法、范围与限制、作者与来源；章节相对链接在当前内容中不存在。
- 自写结构化块渲染或引入 Markdown 包：选择 `flutter_markdown_plus`，正文保持 Markdown；由于应用使用 `material_ui` 的 `ThemeData`，样式表需手工构造，不调用 `fromTheme`。
- 多步决策树或多入口向导：选择五个模块各一个单屏「选情况 → 出结果」向导，不判分、不保存结果，避免在冲刺场景增加操作层级。
- 逻辑导引只做时间线或只做问题分流：选择双视角——上半「你现在卡在哪」、下半「按备考顺序」，并标注完形/写作无真题练习。
- 入口布局：目录页 AppBar 直接放入口；阅读页 AppBar 操作已拥挤，改为「更多」菜单；题目页与生词本入口按场景分别落到决策向导与模块首页。

## Consequences

- `content.sqlite` schema v2 → v3，应用 bootstrap 校验版本升到 3；`content_version` 升至 `2026-12-17.1`，样例与真实内容库均需重建。
- 正文改由 `.agents/skills/wangwushu-kaoyan-*` 与 `pipeline/config/methods.yaml` 共同驱动；修改方法内容或向导需要重新构建内容库并随安装包发布。
- 新增 `flutter_markdown_plus` 依赖；方法内容使用该库渲染，决策向导与入口使用现有 Material 组件。
- 方法内容来自王无术视频转写笔记，应用内保留作者、来源视频与「学习笔记」说明，不充当真题资料；版权边界写入 `COPYRIGHT.md`。
- 决策向导无状态：离开页面即清空选择，不进入进度库。
