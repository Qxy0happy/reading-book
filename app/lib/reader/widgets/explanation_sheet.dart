import 'dart:async';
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

class ExplanationSheet extends StatefulWidget {
  const ExplanationSheet({
    super.key,
    required this.controller,
    required this.onOpenApiSettings,
  });

  final ExplanationController controller;
  final VoidCallback onOpenApiSettings;

  @override
  State<ExplanationSheet> createState() => _ExplanationSheetState();
}

class _ExplanationSheetState extends State<ExplanationSheet> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.controller.start());
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = math.min(size.width * _sheetWidthFraction, _maxSheetWidth);
    final maxHeight = size.height * _sheetMaxHeightFraction;
    final theme = Theme.of(context);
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
          child: ListenableBuilder(
            listenable: widget.controller,
            builder: (context, _) {
              final controller = widget.controller;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(controller: controller),
                  if (_needsConfigAction(controller))
                    _ConfigBanner(onOpenApiSettings: widget.onOpenApiSettings),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _SentenceQuote(query: controller.query),
                          const SizedBox(height: 16),
                          if (controller.hasReasoning) ...[
                            _ReasoningBlock(controller: controller),
                            const SizedBox(height: 16),
                          ],
                          _StatusBody(
                            controller: controller,
                            onOpenApiSettings: widget.onOpenApiSettings,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_showsFooter(controller) &&
                      (controller.modelName != null ||
                          controller.statusLabel != null))
                    _Footer(
                      modelName: controller.modelName,
                      statusLabel: controller.statusLabel,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

bool _showsFooter(ExplanationController controller) =>
    switch (controller.phase) {
      ExplanationPhase.streaming ||
      ExplanationPhase.completed ||
      ExplanationPhase.cacheHit ||
      ExplanationPhase.stale => true,
      _ => false,
    };

/// 已有缓存/生词但缺少可用方案时，给出可见的设置入口。
bool _needsConfigAction(ExplanationController controller) =>
    !controller.hasUsableConfig &&
    (controller.phase == ExplanationPhase.cacheHit ||
        controller.phase == ExplanationPhase.completed ||
        controller.phase == ExplanationPhase.stale);

class _ConfigBanner extends StatelessWidget {
  const _ConfigBanner({required this.onOpenApiSettings});

  final VoidCallback onOpenApiSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('explanation-config-banner'),
      padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      child: Row(
        children: [
          Icon(
            Icons.key_off_outlined,
            size: 16,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '没有可用的 API 方案或 Key',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('explanation-config-action'),
            onPressed: onOpenApiSettings,
            child: const Text('配置 API 方案'),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});

  final ExplanationController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = controller.query;
    final lemma =
        controller.explanation?.lemma ??
        controller.partial?.lemma ??
        query.selectedText;
    final showOriginal =
        lemma.trim().toLowerCase() != query.selectedText.trim().toLowerCase();
    return Container(
      key: const ValueKey('explanation-sheet-header'),
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  lemma,
                  key: const ValueKey('explanation-lemma'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (showOriginal)
                  Text(
                    '原文: ${query.selectedText}',
                    key: const ValueKey('explanation-original'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('explanation-star'),
            tooltip: controller.isStarred ? '移出生词本' : '加入生词本',
            icon: Icon(controller.isStarred ? Icons.star : Icons.star_border),
            onPressed: controller.canStar
                ? () => controller.toggleStar()
                : null,
          ),
          IconButton(
            key: const ValueKey('explanation-regenerate'),
            tooltip: '重新生成',
            icon: const Icon(Icons.refresh),
            onPressed: controller.canRegenerate
                ? () => controller.regenerate()
                : null,
          ),
          IconButton(
            tooltip: '关闭',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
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

class _ReasoningBlock extends StatelessWidget {
  const _ReasoningBlock({required this.controller});

  final ExplanationController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = controller.reasoningDuration;
    if (duration != null) {
      final seconds = (duration.inMilliseconds / 1000).toStringAsFixed(1);
      return Column(
        key: const ValueKey('explanation-reasoning'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: const ValueKey('explanation-reasoning-toggle'),
            borderRadius: BorderRadius.circular(8),
            onTap: controller.toggleReasoning,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '已完成思考 · ${seconds}s',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  Icon(
                    controller.reasoningExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          if (controller.reasoningExpanded)
            Container(
              key: const ValueKey('explanation-reasoning-text'),
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                controller.reasoningText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
              ),
            ),
        ],
      );
    }

    return Container(
      key: const ValueKey('explanation-reasoning'),
      decoration: BoxDecoration(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: _ReasoningPreview(text: controller.reasoningText),
    );
  }
}

class _ReasoningPreview extends StatefulWidget {
  const _ReasoningPreview({required this.text});

  final String text;

  @override
  State<_ReasoningPreview> createState() => _ReasoningPreviewState();
}

class _ReasoningPreviewState extends State<_ReasoningPreview> {
  final ScrollController _scrollController = ScrollController();
  bool _follow = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _scheduleFollow();
  }

  @override
  void didUpdateWidget(covariant _ReasoningPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text && _follow) {
      _scheduleFollow();
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    _follow = position.pixels >= position.maxScrollExtent - 8;
  }

  void _scheduleFollow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 80,
      child: SingleChildScrollView(
        key: const ValueKey('explanation-reasoning-preview'),
        controller: _scrollController,
        child: Text(
          widget.text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

class _StatusBody extends StatelessWidget {
  const _StatusBody({
    required this.controller,
    required this.onOpenApiSettings,
  });

  final ExplanationController controller;
  final VoidCallback onOpenApiSettings;

  @override
  Widget build(BuildContext context) {
    switch (controller.phase) {
      case ExplanationPhase.loading:
        return const _Loading();
      case ExplanationPhase.unconfigured:
        return _Unconfigured(
          message: controller.errorMessage,
          onOpenApiSettings: onOpenApiSettings,
        );
      case ExplanationPhase.error:
        return _ErrorState(
          message: controller.errorMessage,
          onRetry: controller.retry,
          onOpenApiSettings: onOpenApiSettings,
        );
      case ExplanationPhase.streaming:
      case ExplanationPhase.completed:
      case ExplanationPhase.cacheHit:
        return _Sections(controller: controller);
      case ExplanationPhase.stale:
        return _Stale(controller: controller);
    }
  }
}

class _Stale extends StatelessWidget {
  const _Stale({required this.controller});

  final ExplanationController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('explanation-stale'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.history_toggle_off,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  controller.errorMessage ?? '缓存已失效',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              FilledButton(
                key: const ValueKey('explanation-stale-regenerate'),
                onPressed: controller.canRegenerate
                    ? () => controller.regenerate()
                    : null,
                child: const Text('重新生成'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      key: ValueKey('explanation-loading'),
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _Unconfigured extends StatelessWidget {
  const _Unconfigured({required this.message, required this.onOpenApiSettings});

  final String? message;
  final VoidCallback onOpenApiSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('explanation-unconfigured'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '尚未配置 API 方案或缺少 API Key',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 6),
            Text(
              message!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton(
            onPressed: onOpenApiSettings,
            child: const Text('配置 API 方案'),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({
    required this.message,
    required this.onRetry,
    required this.onOpenApiSettings,
  });

  final String? message;
  final Future<void> Function() onRetry;
  final VoidCallback onOpenApiSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('explanation-error'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.error_outline, color: theme.colorScheme.error),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message ?? '请求失败',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => onRetry(),
                child: const Text('重试'),
              ),
              TextButton(
                onPressed: onOpenApiSettings,
                child: const Text('检查 API 设置'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Sections extends StatelessWidget {
  const _Sections({required this.controller});

  final ExplanationController controller;

  @override
  Widget build(BuildContext context) {
    final partial = controller.partial;
    final explanation = controller.explanation;
    final contextMeaning =
        explanation?.contextMeaning ?? partial?.contextMeaning ?? '';
    final morphology = explanation?.morphology ?? partial?.morphology;
    final usage = explanation?.usage ?? partial?.usage;
    final isLoading = controller.isStreaming && contextMeaning.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isLoading) ...[
          const LinearProgressIndicator(key: ValueKey('explanation-streaming')),
          const SizedBox(height: 12),
        ],
        if (contextMeaning.trim().isNotEmpty)
          _Section(
            key: const ValueKey('explanation-context'),
            title: '本句语境释义',
            text: contextMeaning,
            emphasis: true,
          ),
        if (morphology != null && morphology.trim().isNotEmpty)
          _Section(
            key: const ValueKey('explanation-morphology'),
            title: '构词方法',
            text: morphology,
          ),
        if (usage != null && usage.trim().isNotEmpty)
          _Section(
            key: const ValueKey('explanation-usage'),
            title: '常用用法',
            text: usage,
          ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    super.key,
    required this.title,
    required this.text,
    this.emphasis = false,
  });

  final String title;
  final String text;
  final bool emphasis;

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
              color: emphasis ? theme.colorScheme.primary : null,
            ),
          ),
          const SizedBox(height: 6),
          Text(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.6)),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.modelName,
    required this.statusLabel,
    required this.color,
  });

  final String? modelName;
  final String? statusLabel;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('explanation-footer'),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: Text(
        [
          if (modelName != null && modelName!.isNotEmpty) modelName!,
          if (statusLabel != null && statusLabel!.isNotEmpty) statusLabel!,
        ].join(' · '),
        style: theme.textTheme.bodySmall?.copyWith(color: color),
      ),
    );
  }
}
