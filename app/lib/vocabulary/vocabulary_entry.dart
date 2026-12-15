import 'package:flutter/foundation.dart';

import '../ai/ai_request.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import '../reader/explanation_controller.dart';
import '../reader/text_selection.dart';

export 'vocabulary_entry_state.dart';

const String unlocatableVocabularyEntryMessage = '原文无法定位，请回到正文重新查询';

/// 在篇目内容中定位生词条目：优先用保存的偏移，偏移失效时按句键与原文回退。
TextSelectionInfo? locateVocabularyEntry({
  required PassageContent content,
  required VocabularyEntry entry,
}) {
  Paragraph? paragraph;
  for (final candidate in content.paragraphs) {
    if (candidate.key == entry.paragraphKey) {
      paragraph = candidate;
      break;
    }
  }
  if (paragraph == null) return null;

  final sentences = content.sentencesFor(entry.paragraphKey);
  if (!sentences.any((sentence) => sentence.key == entry.sentenceKey)) {
    return null;
  }
  final mapper = ParagraphSelectionMapper.build(
    passageKey: entry.passageKey,
    paragraph: paragraph,
    sentences: sentences,
  );
  final direct = mapper.infoForRange(
    start: entry.startOffset,
    end: entry.endOffset,
  );
  if (direct != null && direct.sentenceKey == entry.sentenceKey) {
    return direct;
  }
  return mapper.infoForText(entry.selectedText, sentenceKey: entry.sentenceKey);
}

@immutable
class VocabularyUnderlineRange {
  const VocabularyUnderlineRange({
    required this.entry,
    required this.start,
    required this.end,
  });

  final VocabularyEntry entry;
  final int start;
  final int end;
}

/// 正文划线资格：属于当前段落、未掌握、条目内容版本当前、偏移与原文匹配，
/// 重叠时先到先得；不依赖释义缓存是否存在。
List<VocabularyUnderlineRange> vocabularyUnderlineRanges({
  required String paragraphKey,
  required String paragraphText,
  required String contentVersion,
  required List<VocabularyEntry> entries,
}) {
  final valid = <VocabularyUnderlineRange>[];
  for (final entry in entries) {
    if (entry.paragraphKey != paragraphKey) continue;
    if (entry.status != VocabularyStatus.learning) continue;
    if (entry.contentVersion != contentVersion) continue;
    if (entry.startOffset < 0 ||
        entry.endOffset > paragraphText.length ||
        entry.startOffset >= entry.endOffset) {
      continue;
    }
    final occurrence = paragraphText.substring(
      entry.startOffset,
      entry.endOffset,
    );
    if (normalizeQuery(occurrence) != entry.normalizedText) continue;
    valid.add(
      VocabularyUnderlineRange(
        entry: entry,
        start: entry.startOffset,
        end: entry.endOffset,
      ),
    );
  }
  valid.sort((a, b) => a.start.compareTo(b.start));
  final selected = <VocabularyUnderlineRange>[];
  var cursor = 0;
  for (final range in valid) {
    if (range.start < cursor) continue;
    selected.add(range);
    cursor = range.end;
  }
  return selected;
}

sealed class VocabularyEntryOpening {
  const VocabularyEntryOpening();
}

final class VocabularyEntryLocated extends VocabularyEntryOpening {
  const VocabularyEntryLocated(this.controller);

  final ExplanationController controller;
}

final class VocabularyEntryUnlocatable extends VocabularyEntryOpening {
  const VocabularyEntryUnlocatable();
}

/// 统一生词入口：定位条目并构造带 entry 的 ExplanationController，不处理 UI。
VocabularyEntryOpening prepareVocabularyEntry({
  required PassageContent content,
  required VocabularyEntry entry,
  required String contentVersion,
  required AiRequestRunner aiRequest,
  ExplanationStore? explanationStore,
}) {
  final query = locateVocabularyEntry(content: content, entry: entry);
  if (query == null) return const VocabularyEntryUnlocatable();
  return VocabularyEntryLocated(
    ExplanationController(
      query: query,
      aiRequest: aiRequest,
      contentVersion: contentVersion,
      explanationStore: explanationStore,
      entry: entry,
    ),
  );
}
