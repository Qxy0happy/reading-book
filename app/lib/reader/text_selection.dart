import 'package:flutter/foundation.dart';

import '../domain/models.dart';

final RegExp _unicodeWhitespace = RegExp(r'\s+', unicode: true);
final RegExp _edgeNonAlphanumeric = RegExp(
  r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$',
  unicode: true,
);

@immutable
class SentenceRange {
  const SentenceRange({
    required this.sentenceKey,
    required this.text,
    required this.translation,
    required this.start,
    required this.end,
  });

  final String sentenceKey;
  final String text;
  final String? translation;

  /// UTF-16 offsets into the owning paragraph, end exclusive.
  final int start;
  final int end;

  bool contains(int offset) => offset >= start && offset < end;
}

@immutable
class TextSelectionInfo {
  const TextSelectionInfo({
    required this.passageKey,
    required this.paragraphKey,
    required this.sentenceKey,
    required this.selectedText,
    required this.normalizedText,
    required this.startOffset,
    required this.endOffset,
    required this.sentenceText,
    required this.sentenceTranslation,
    required this.paragraphText,
  });

  final String passageKey;
  final String paragraphKey;
  final String sentenceKey;

  /// Selection with surrounding whitespace trimmed.
  final String selectedText;

  /// Cache key: trimmed, collapsed, lower-cased, punctuation-trimmed.
  final String normalizedText;

  /// UTF-16 offsets into [paragraphText], end exclusive, after trimming.
  final int startOffset;
  final int endOffset;

  final String sentenceText;
  final String? sentenceTranslation;
  final String paragraphText;

  int get wordCount => countWords(selectedText);

  ExplanationKey get explanationKey => ExplanationKey(
    passageKey: passageKey,
    sentenceKey: sentenceKey,
    normalizedText: normalizedText,
  );
}

class ParagraphSelectionMapper {
  ParagraphSelectionMapper({
    required this.passageKey,
    required this.paragraphKey,
    required this.paragraphText,
    required this.ranges,
    required this.isMappable,
  });

  final String passageKey;
  final String paragraphKey;
  final String paragraphText;
  final List<SentenceRange> ranges;
  final bool isMappable;

  static ParagraphSelectionMapper build({
    required String passageKey,
    required Paragraph paragraph,
    required List<Sentence> sentences,
  }) {
    final ranges = <SentenceRange>[];
    var cursor = 0;
    var isMappable = sentences.isNotEmpty;
    for (final sentence in sentences) {
      final start = paragraph.textEn.indexOf(sentence.textEn, cursor);
      if (start < 0) {
        isMappable = false;
        debugPrint(
          'ParagraphSelectionMapper: 无法在 ${paragraph.key} 中顺序定位句子 '
          '${sentence.key}',
        );
        break;
      }
      final end = start + sentence.textEn.length;
      ranges.add(
        SentenceRange(
          sentenceKey: sentence.key,
          text: sentence.textEn,
          translation: sentence.textZh,
          start: start,
          end: end,
        ),
      );
      cursor = end;
    }
    return ParagraphSelectionMapper(
      passageKey: passageKey,
      paragraphKey: paragraph.key,
      paragraphText: paragraph.textEn,
      ranges: List.unmodifiable(ranges),
      isMappable: isMappable,
    );
  }

  TextSelectionInfo? infoFor({required int start, required int end}) {
    final info = infoForRange(start: start, end: end);
    if (info == null) return null;
    final count = info.wordCount;
    if (count < 1 || count > 5) return null;
    return info;
  }

  TextSelectionInfo? infoForRange({required int start, required int end}) {
    if (!isMappable) return null;
    if (start < 0 || end > paragraphText.length || start >= end) return null;

    final raw = paragraphText.substring(start, end);
    final selectedText = raw.trim();
    if (selectedText.isEmpty) return null;
    final startOffset = start + (raw.length - raw.trimLeft().length);
    final endOffset = end - (raw.length - raw.trimRight().length);

    for (final range in ranges) {
      if (startOffset >= range.start && endOffset <= range.end) {
        return TextSelectionInfo(
          passageKey: passageKey,
          paragraphKey: paragraphKey,
          sentenceKey: range.sentenceKey,
          selectedText: paragraphText.substring(startOffset, endOffset),
          normalizedText: normalizeQuery(selectedText),
          startOffset: startOffset,
          endOffset: endOffset,
          sentenceText: range.text,
          sentenceTranslation: range.translation,
          paragraphText: paragraphText,
        );
      }
    }
    return null;
  }

  TextSelectionInfo? infoForText(String text, {String? sentenceKey}) {
    if (!isMappable || text.isEmpty) return null;
    var from = 0;
    while (true) {
      final index = paragraphText.indexOf(text, from);
      if (index < 0) return null;
      final info = infoForRange(start: index, end: index + text.length);
      if (info != null &&
          (sentenceKey == null || info.sentenceKey == sentenceKey)) {
        return info;
      }
      from = index + 1;
    }
  }
}

int countWords(String text) {
  if (text.isEmpty) return 0;
  var count = 0;
  for (final token in text.split(_unicodeWhitespace)) {
    final core = token.replaceAll(_edgeNonAlphanumeric, '');
    if (core.isNotEmpty) count++;
  }
  return count;
}

String normalizeQuery(String text) {
  final collapsed = text
      .trim()
      .replaceAll(_unicodeWhitespace, ' ')
      .toLowerCase();
  return collapsed.replaceAll(_edgeNonAlphanumeric, '').trim();
}
