import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../explanation_controller.dart';
import '../text_selection.dart';

const double _maxSheetWidth = 640;
const double _sheetWidthFraction = 0.88;
const double _sheetMaxHeightFraction = 0.75;

Future<void> showExplanationSheet(
  BuildContext context, {
  required ExplanationController controller,
  required VoidCallback onOpenApiSettings,
}) async {
  try {
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (context) => ExplanationSheet(
        controller: controller,
        onOpenApiSettings: onOpenApiSettings,
      ),
    );
  } finally {
    controller.dispose();
  }
}

class ExplanationSheet extends StatelessWidget {
  const ExplanationSheet({
    super.key,
    required this.controller,
    required this.onOpenApiSettings,
  });

  final ExplanationController controller;
  final VoidCallback onOpenApiSettings;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = math.min(size.width * _sheetWidthFraction, _maxSheetWidth);
    final maxHeight = size.height * _sheetMaxHeightFraction;
    final theme = Theme.of(context);
    final query = controller.query;
    return Dialog(
      insetPadding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        key: const ValueKey('explanation-sheet'),
        width: width,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                key: const ValueKey('explanation-sheet-header'),
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: theme.dividerColor)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        query.selectedText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '关闭',
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SentenceQuote(query: query),
                      const SizedBox(height: 16),
                      const _SkeletonSection(
                        title: '推理过程',
                        hint: '模型推理内容将显示在这里',
                      ),
                      const _SkeletonSection(
                        title: '本句语境释义',
                        hint: '结合本句的释义将显示在这里',
                      ),
                      const _SkeletonSection(
                        title: '构词方法',
                        hint: '有可靠词根或词缀时显示',
                      ),
                      const _SkeletonSection(
                        title: '常用用法',
                        hint: '常见义项与搭配将显示在这里',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SentenceQuote extends StatefulWidget {
  const _SentenceQuote({required this.query});

  final TextSelectionInfo query;

  @override
  State<_SentenceQuote> createState() => _SentenceQuoteState();
}

class _SentenceQuoteState extends State<_SentenceQuote> {
  bool _expanded = false;

  TextSpan _sentenceSpan(ThemeData theme) {
    final sentence = widget.query.sentenceText;
    final selected = widget.query.selectedText;
    final baseStyle = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.5,
    );
    final highlightStyle = baseStyle?.copyWith(
      color: theme.colorScheme.onSurface,
      fontWeight: FontWeight.w700,
      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
    );
    final start = selected.isEmpty
        ? -1
        : sentence.toLowerCase().indexOf(selected.toLowerCase());
    if (start < 0) {
      return TextSpan(text: sentence, style: baseStyle);
    }
    final end = start + selected.length;
    return TextSpan(
      style: baseStyle,
      children: [
        if (start > 0) TextSpan(text: sentence.substring(0, start)),
        TextSpan(text: sentence.substring(start, end), style: highlightStyle),
        if (end < sentence.length) TextSpan(text: sentence.substring(end)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      key: const ValueKey('explanation-sentence'),
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text.rich(
          _sentenceSpan(theme),
          key: const ValueKey('explanation-sentence-text'),
          maxLines: _expanded ? null : 2,
          overflow: _expanded ? null : TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _SkeletonSection extends StatelessWidget {
  const _SkeletonSection({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}
