import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/models.dart';
import '../../shared/theme.dart';
import '../reader_controller.dart';
import '../text_selection.dart';

class PassageReader extends StatelessWidget {
  const PassageReader({
    super.key,
    required this.controller,
    required this.settings,
    required this.onExplain,
    this.vocabularyEntries = const [],
    this.contentVersion = '',
    this.onVocabularyTap,
  });

  final ReaderController controller;
  final ReaderSettings settings;
  final ValueChanged<TextSelectionInfo> onExplain;
  final List<VocabularyEntry> vocabularyEntries;
  final String contentVersion;
  final ValueChanged<VocabularyEntry>? onVocabularyTap;

  @override
  Widget build(BuildContext context) {
    final content = controller.content;
    if (content == null) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return ListView(
      controller: controller.scrollController,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 48),
      children: [
        _PassageHeader(passage: content.passage, settings: settings),
        const SizedBox(height: 12),
        for (final paragraph in content.paragraphs)
          Padding(
            key: controller.paragraphKeys[paragraph.key],
            padding: const EdgeInsets.only(bottom: 8),
            child: ParagraphBlock(
              paragraph: paragraph,
              selectionMapper: controller.selectionMappers[paragraph.key]!,
              expanded: controller.expandedParagraphKeys.contains(
                paragraph.key,
              ),
              settings: settings,
              onExplain: onExplain,
              onToggleTranslation: () =>
                  controller.toggleParagraph(paragraph.key),
              vocabularyEntries: vocabularyEntries,
              contentVersion: contentVersion,
              onVocabularyTap: onVocabularyTap,
            ),
          ),
        if (content.options.isNotEmpty) ...[
          const SizedBox(height: 12),
          Divider(color: theme.dividerColor),
          const SizedBox(height: 12),
          Text('选项', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final option in content.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 28,
                    child: Text(
                      '${option.optionKey}.',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      option.textEn,
                      style: AppTheme.readerStyle(settings),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _PassageHeader extends StatelessWidget {
  const _PassageHeader({required this.passage, required this.settings});

  final Passage passage;
  final ReaderSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${passage.year} · ${passage.label}',
          style: theme.textTheme.labelMedium?.copyWith(
            letterSpacing: 0.8,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (passage.hasTitle) ...[
          const SizedBox(height: 6),
          Text(
            passage.displayTitle,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          '${passage.wordCount} 词',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (passage.sourceNote != null && passage.sourceNote!.isNotEmpty)
          Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: Text(
                '文章信息',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              children: [
                Text(
                  passage.sourceNote!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        Divider(color: theme.dividerColor),
      ],
    );
  }
}

class ParagraphBlock extends StatefulWidget {
  const ParagraphBlock({
    super.key,
    required this.paragraph,
    required this.selectionMapper,
    required this.expanded,
    required this.settings,
    required this.onExplain,
    required this.onToggleTranslation,
    this.vocabularyEntries = const [],
    this.contentVersion = '',
    this.onVocabularyTap,
  });

  final Paragraph paragraph;
  final ParagraphSelectionMapper selectionMapper;
  final bool expanded;
  final ReaderSettings settings;
  final ValueChanged<TextSelectionInfo> onExplain;
  final VoidCallback onToggleTranslation;
  final List<VocabularyEntry> vocabularyEntries;
  final String contentVersion;
  final ValueChanged<VocabularyEntry>? onVocabularyTap;

  @override
  State<ParagraphBlock> createState() => _ParagraphBlockState();
}

class _UnderlineRange {
  const _UnderlineRange({
    required this.entry,
    required this.start,
    required this.end,
  });

  final VocabularyEntry entry;
  final int start;
  final int end;
}

class _ParagraphBlockState extends State<ParagraphBlock> {
  static const double _underlineOpacity = 0.45;

  final Map<String, TapGestureRecognizer> _recognizers = {};

  @override
  void didUpdateWidget(covariant ParagraphBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.vocabularyEntries, widget.vocabularyEntries) ||
        oldWidget.contentVersion != widget.contentVersion ||
        oldWidget.paragraph.key != widget.paragraph.key ||
        oldWidget.paragraph.textEn != widget.paragraph.textEn) {
      _keepRecognizers(
        _underlineRanges().map((range) => range.entry.id).toSet(),
      );
    }
  }

  @override
  void dispose() {
    for (final recognizer in _recognizers.values) {
      recognizer.dispose();
    }
    _recognizers.clear();
    super.dispose();
  }

  TapGestureRecognizer _recognizerFor(VocabularyEntry entry) {
    final recognizer = _recognizers.putIfAbsent(
      entry.id,
      TapGestureRecognizer.new,
    );
    recognizer.onTap = () => widget.onVocabularyTap?.call(entry);
    return recognizer;
  }

  void _keepRecognizers(Set<String> activeIds) {
    final stale = _recognizers.keys
        .where((id) => !activeIds.contains(id))
        .toList(growable: false);
    for (final id in stale) {
      _recognizers.remove(id)?.dispose();
    }
  }

  List<_UnderlineRange> _underlineRanges() {
    final text = widget.paragraph.textEn;
    final valid = <_UnderlineRange>[];
    for (final entry in widget.vocabularyEntries) {
      if (entry.paragraphKey != widget.paragraph.key) continue;
      if (entry.status != VocabularyStatus.learning) continue;
      if (entry.contentVersion != widget.contentVersion) continue;
      if (entry.startOffset < 0 ||
          entry.endOffset > text.length ||
          entry.startOffset >= entry.endOffset) {
        continue;
      }
      final occurrence = text.substring(entry.startOffset, entry.endOffset);
      if (normalizeQuery(occurrence) != entry.normalizedText) continue;
      valid.add(
        _UnderlineRange(
          entry: entry,
          start: entry.startOffset,
          end: entry.endOffset,
        ),
      );
    }
    valid.sort((a, b) => a.start.compareTo(b.start));
    final selected = <_UnderlineRange>[];
    var cursor = 0;
    for (final range in valid) {
      if (range.start < cursor) continue;
      selected.add(range);
      cursor = range.end;
    }
    return selected;
  }

  TextSpan _buildEnglishSpan(BuildContext context) {
    final text = widget.paragraph.textEn;
    final baseStyle = AppTheme.readerStyle(widget.settings);
    final ranges = _underlineRanges();
    if (ranges.isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }
    final underlineColor = Theme.of(context).colorScheme.primary
        .withValues(alpha: _underlineOpacity);
    final children = <InlineSpan>[];
    var cursor = 0;
    for (final range in ranges) {
      if (range.start > cursor) {
        children.add(TextSpan(text: text.substring(cursor, range.start)));
      }
      children.add(
        TextSpan(
          text: text.substring(range.start, range.end),
          style: TextStyle(
            decoration: TextDecoration.underline,
            decorationStyle: TextDecorationStyle.dashed,
            decorationColor: underlineColor,
          ),
          recognizer: _recognizerFor(range.entry),
        ),
      );
      cursor = range.end;
    }
    if (cursor < text.length) {
      children.add(TextSpan(text: text.substring(cursor)));
    }
    return TextSpan(style: baseStyle, children: children);
  }

  Widget _contextMenuBuilder(
    BuildContext context,
    EditableTextState editableTextState,
  ) {
    final items = List<ContextMenuButtonItem>.of(
      editableTextState.contextMenuButtonItems,
    );
    final selection = editableTextState.textEditingValue.selection;
    if (selection.isValid && !selection.isCollapsed) {
      final info = widget.selectionMapper.infoFor(
        start: selection.start,
        end: selection.end,
      );
      if (info != null) {
        items.add(
          ContextMenuButtonItem(
            label: '解释',
            onPressed: () {
              editableTextState.hideToolbar();
              widget.onExplain(info);
            },
          ),
        );
      }
    }
    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: editableTextState.contextMenuAnchors,
      buttonItems: items,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final translationColor = theme.colorScheme.onSurfaceVariant;
    final paragraph = widget.paragraph;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (paragraph.headingEn != null) ...[
            Text(
              paragraph.headingEn!,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
          ],
          if (paragraph.speaker != null || paragraph.label != null) ...[
            Text(
              [
                paragraph.speaker,
                paragraph.label,
              ].whereType<String>().join(' · '),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
          ],
          SelectableText.rich(
            _buildEnglishSpan(context),
            contextMenuBuilder: _contextMenuBuilder,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: widget.expanded
                ? GestureDetector(
                    key: ValueKey('translation-area-${paragraph.key}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onToggleTranslation,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Divider(color: theme.dividerColor),
                          const SizedBox(height: 12),
                          if (paragraph.hasTranslation)
                            Text(
                              paragraph.textZh!,
                              style: AppTheme.translationStyle(widget.settings)
                                  .copyWith(color: translationColor),
                            )
                          else
                            Text(
                              '暂无译文',
                              style: AppTheme.translationStyle(widget.settings)
                                  .copyWith(color: translationColor),
                            ),
                          if (paragraph.isMachine) ...[
                            const SizedBox(height: 6),
                            Text(
                              '机器译文',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: ValueKey('translation-toggle-${paragraph.key}'),
              onPressed: widget.onToggleTranslation,
              child: Text(widget.expanded ? '收起译文' : '译文'),
            ),
          ),
        ],
      ),
    );
  }
}
