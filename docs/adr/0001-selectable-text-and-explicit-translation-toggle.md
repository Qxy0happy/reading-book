# 阅读页用可选择文本，段落译文改为显式开关

阅读页需要长按/拖选英文以查询词汇，英文正文因此改为 `SelectableText.rich`。`SelectableText` 会消费父级 `InkWell` 的 tap（已用 widget test 验证），所以段落译文不能再靠点按整段切换；改为段末「译文 / 收起译文」按钮，中文译文区域点击仍可收起，顶部全局「显示译文 / 隐藏译文」保留。

## Considered Options

- `SelectionArea` + 保留整段点按：实测父级 tap 不触发，需要额外手势 hack。
- 自绘选择层：成本与风险过高。
