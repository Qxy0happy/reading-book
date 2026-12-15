import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';

class MethodMarkdown extends StatelessWidget {
  const MethodMarkdown({super.key, required this.data});

  final String data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = (theme.textTheme.bodyMedium ?? const TextStyle())
        .copyWith(fontSize: 15, height: 1.65);
    final mutedStyle = textStyle.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final heading = (theme.textTheme.titleMedium ?? textStyle).copyWith(
      fontWeight: FontWeight.w700,
    );
    final style = MarkdownStyleSheet(
      p: textStyle,
      a: textStyle.copyWith(
        color: theme.colorScheme.primary,
        decoration: TextDecoration.underline,
      ),
      code: textStyle.copyWith(
        fontFamily: 'monospace',
        fontSize: 13,
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
      ),
      h1: (theme.textTheme.headlineSmall ?? textStyle).copyWith(
        fontWeight: FontWeight.w700,
      ),
      h2: (theme.textTheme.titleLarge ?? textStyle).copyWith(
        fontWeight: FontWeight.w700,
      ),
      h3: heading,
      h4: (theme.textTheme.bodyLarge ?? textStyle).copyWith(
        fontWeight: FontWeight.w700,
      ),
      strong: textStyle.copyWith(fontWeight: FontWeight.w700),
      em: textStyle.copyWith(fontStyle: FontStyle.italic),
      blockquote: mutedStyle,
      blockquoteDecoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      blockquotePadding: const EdgeInsets.all(12),
      listBullet: textStyle,
      tableHead: textStyle.copyWith(fontWeight: FontWeight.w700, fontSize: 13),
      tableBody: textStyle.copyWith(fontSize: 13, height: 1.5),
      tableBorder: TableBorder.all(color: theme.dividerColor),
      tableCellsPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      blockSpacing: 12,
      textScaler: MediaQuery.textScalerOf(context),
    );
    return MarkdownBody(data: data, selectable: true, styleSheet: style);
  }
}
