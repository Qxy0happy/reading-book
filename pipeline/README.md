# readingbook-pipeline

把源 markdown 转成可校验的 `content.sqlite`。

## 命令

```bash
cd pipeline
uv sync --locked
uv run readingbook-build
uv run readingbook-validate
uv run readingbook-inspect
uv run pytest
```

- `readingbook-build` 默认读取 `config/manifest.sample.yaml`，从 `config/sample-source.md` 构建原创示例到 `../content/content.sqlite`；不会覆盖 `app/assets/content.sqlite`。
- 需要复制到应用资源时显式传入 `--app-assets ../app/assets/content.sqlite`。
- `readingbook-validate` 检查 schema、`user_version`、段落/句子序、英文拼接、译文状态、Part A 题目（每篇 5 题、每题 A–D 四个选项、答案字母合法），以及方法模块、文档清理标记与决策向导选项。
- `readingbook-inspect` 打印篇目、段落、句子与题目计数。
- 使用本地真实资料时，显式传入 `--manifest config/manifest.yaml`；真实内容库不要提交到公开仓库，除非你拥有相应权利。

## 结构与 schema

- `src/readingbook_pipeline/sources/huangpishu.py`：2024–2025 精编版适配器。
- `src/readingbook_pipeline/sources/jingjiang.py`：2004–2023 逐词逐句精讲册适配器。
- `src/readingbook_pipeline/sources/questions.py`：Part A 题干、选项、答案与解析适配器。
- `src/readingbook_pipeline/segment.py`：切句与词数。
- `src/readingbook_pipeline/build_sqlite.py`：SQLite 构建与校验。
- `src/readingbook_pipeline/methods.py`：解析 `.agents/skills/wangwushu-kaoyan-*` 与 `config/methods.yaml`，剥离 agent 专用脚手架并生成方法模块与决策向导草稿。
- `config/methods.yaml`：五个方法模块的顺序、标题、一句话定位与决策向导（提示、选项、结果）。
- `config/content-schema.sql`：内容库 schema 构建输入（schema v3）。

schema v2 在 v1 的 `paper`/`passage`/`paragraph`/`sentence` 之外新增：

- `question`：`passage_id`、题号（2004 为 41–60，2005 起为 21–40）、题干、答案字母、可选解析与解析来源（`zhutijiexi`/`huangpishu`）。
- `question_option`：每题的 A–D 四个选项，按 `ordinal` 1–4 排列。

篇目与题目按题号段关联：Text 1–4 分别对应 21–25/26–30/31–35/36–40（2004 为 41–45/…/56–60）。每篇必须凑齐 5 题 × 4 选项且答案合法，否则整篇不写题目行；真实清单（非 sample）缺题会被校验判为错误。

schema v3 新增方法内容表：

- `method_module`：`key`（planning/vocab/reading/cloze/writing）、标题、来源标题、一句话定位、作者、来源说明、来源列表、范围与限制、显示顺序。
- `method_document`：模块下的 `core`、`chapter`、`cheatsheet`、`glossary`、`patterns` 文档；`markdown` 为剥离 agent 脚手架后的正文。
- `decision_wizard` / `wizard_option`：每个模块一个单屏决策向导，选项按 `ordinal` 排列，包含标签、结果标题与结果正文。

方法正文由 `.agents/skills/wangwushu-kaoyan-*` 提供；`config/methods.yaml` 只声明模块顺序、定位与决策向导。校验会检查五个模块是否齐全、每个模块的必备文档、向导选项，以及正文中不得残留 `argument-hint`、「如何使用本技能」、主题索引、`/tmp` 路径等脚手架。

## 题目与解析清单

每套试卷在 `config/manifest.yaml` 中增加 `questions`：

```yaml
  questions:
    source_path: ../00.Past Papers [Translation]/outputs/2005年真题及答案速查/markdown.md
    layout: paper            # 默认值；黄皮书用 huangpishu
    explanations:
    - path: ../00.Past Papers [Translation]/outputs/2005年真题逐题细解/markdown.md
      source: zhutijiexi
```

- `source_path` 同时提供题干、选项和答案；`layout: paper` 支持同格表格、分列表格、纯文本 `~` 区间、每行一个区间、行内 `Text 1 21. D` 与 HTML 表格六种答案格式。`layout: huangpishu` 只取该年份的「试题」段，避免同文件中的「精解」段重复入库。
- `explanations` 按顺序尝试，逐题细解优先；找不到的题再回落到黄皮书的「正误判断」表。解析会剥离重复的题干、选项、中文译文与「选项出处」，保留「路径一/路径二/干扰排除/考点剖析」等正文，并清理图片、页码与公众号噪声。
- sample 清单可以省略 `questions`，构建结果不含题目行；非 sample 清单的每套试卷都必须配置 `questions`。

## 示例内容

`config/sample-source.md` 的正文与译文均为本项目原创，用于流水线开发与测试。仓库中 `app/assets/content.sqlite` 已包含 2004–2025 年 Part A 共 88 篇与方法内容，构建示例不会覆盖它。
