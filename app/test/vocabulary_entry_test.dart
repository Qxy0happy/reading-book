import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/ai/ai_request.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/vocabulary/vocabulary_entry.dart';

import 'fakes.dart';

const _passageKey = '2024-A-T1';
const _paragraphKey = '2024-A-T1-P01';
const _sentenceKey1 = '2024-A-T1-P01-S01';
const _sentenceKey2 = '2024-A-T1-P01-S02';
const _firstSentence = 'First sentence here.';
const _secondSentence = 'Second sentence follows now.';
const _text = '$_firstSentence $_secondSentence';

PassageContent _content() => const PassageContent(
  passage: Passage(
    key: _passageKey,
    year: 2024,
    part: 'A',
    textNo: 1,
    titleZh: '测试文章',
    titleEn: 'A Test Article',
    sourceNote: null,
    wordCount: 8,
    partBType: null,
    displayOrder: 1,
  ),
  paragraphs: [
    Paragraph(
      key: _paragraphKey,
      ordinal: 1,
      label: null,
      headingEn: null,
      headingZh: null,
      speaker: null,
      textEn: _text,
      textZh: '译文。',
      translationSource: 'source',
      translationStatus: 'source',
    ),
  ],
  sentencesByParagraph: {
    _paragraphKey: [
      Sentence(
        key: _sentenceKey1,
        ordinal: 1,
        textEn: _firstSentence,
        textZh: '第一句。',
        examNo: null,
      ),
      Sentence(
        key: _sentenceKey2,
        ordinal: 2,
        textEn: _secondSentence,
        textZh: '第二句。',
        examNo: null,
      ),
    ],
  },
  gaps: [],
  options: [],
);

VocabularyEntry _entry({
  String id = 'vocab-1',
  String paragraphKey = _paragraphKey,
  String sentenceKey = _sentenceKey1,
  String selectedText = 'sentence',
  String? normalizedText,
  int? startOffset,
  int? endOffset,
  VocabularyStatus status = VocabularyStatus.learning,
  String contentVersion = 'v2',
}) {
  final start = startOffset ?? _text.indexOf(selectedText);
  return VocabularyEntry(
    id: id,
    passageKey: _passageKey,
    sentenceKey: sentenceKey,
    paragraphKey: paragraphKey,
    selectedText: selectedText,
    normalizedText: normalizedText ?? selectedText.toLowerCase(),
    startOffset: start,
    endOffset: endOffset ?? start + selectedText.length,
    status: status,
    contentVersion: contentVersion,
    createdAt: 100,
    updatedAt: 100,
  );
}

Explanation _cached({String contentVersion = 'v2'}) => Explanation(
  id: 'cache-1',
  passageKey: _passageKey,
  sentenceKey: _sentenceKey1,
  paragraphKey: _paragraphKey,
  selectedText: 'sentence',
  normalizedText: 'sentence',
  lemma: 'sentence',
  contextMeaning: '句子。',
  modelName: 'cached-model',
  thinkingEffort: ThinkingEffort.defaultEffort,
  contentVersion: contentVersion,
  createdAt: 100,
  updatedAt: 100,
);

void main() {
  group('失效生词分类', () {
    test('条目版本落后优先判为内容已更新，即使缓存版本当前', () {
      final state = classifyVocabularyEntryState(
        entry: _entry(contentVersion: 'v1'),
        cached: _cached(contentVersion: 'v2'),
        contentVersion: 'v2',
      );

      expect(state, VocabularyEntryState.contentUpdated);
      expect(state.staleLabel, '内容已更新');
    });

    test('条目版本落后且缓存缺失仍优先判为内容已更新', () {
      final state = classifyVocabularyEntryState(
        entry: _entry(contentVersion: 'v1'),
        cached: null,
        contentVersion: 'v2',
      );

      expect(state, VocabularyEntryState.contentUpdated);
      expect(state.staleLabel, '内容已更新');
    });

    test('条目版本当前但缓存缺失判为缓存已失效', () {
      final state = classifyVocabularyEntryState(
        entry: _entry(contentVersion: 'v2'),
        cached: null,
        contentVersion: 'v2',
      );

      expect(state, VocabularyEntryState.cacheMissing);
      expect(state.staleLabel, '缓存已失效');
    });

    test('缓存版本落后判为内容已更新', () {
      final state = classifyVocabularyEntryState(
        entry: _entry(contentVersion: 'v2'),
        cached: _cached(contentVersion: 'v1'),
        contentVersion: 'v2',
      );

      expect(state, VocabularyEntryState.contentUpdated);
    });

    test('条目与缓存版本都当前时有效', () {
      final state = classifyVocabularyEntryState(
        entry: _entry(contentVersion: 'v2'),
        cached: _cached(contentVersion: 'v2'),
        contentVersion: 'v2',
      );

      expect(state, VocabularyEntryState.valid);
      expect(state.isValid, isTrue);
      expect(state.staleLabel, isNull);
    });
  });

  group('生词定位', () {
    test('优先用条目偏移定位，偏移失效时回退到原文查找', () {
      final content = _content();
      final direct = locateVocabularyEntry(
        content: content,
        entry: _entry(startOffset: 6, endOffset: 14),
      );
      expect(direct, isNotNull);
      expect(direct!.selectedText, 'sentence');
      expect(direct.sentenceKey, _sentenceKey1);
      expect(direct.startOffset, 6);

      final fallback = locateVocabularyEntry(
        content: content,
        entry: _entry(startOffset: -1, endOffset: 3),
      );
      expect(fallback, isNotNull);
      expect(fallback!.sentenceKey, _sentenceKey1);
      expect(fallback.startOffset, 6);
    });

    test('偏移失效时按句键回退，不会取到前一句的同词', () {
      final content = _content();
      final expectedStart = _text.indexOf(
        'sentence',
        _firstSentence.length + 1,
      );
      final info = locateVocabularyEntry(
        content: content,
        entry: _entry(sentenceKey: _sentenceKey2, startOffset: 0, endOffset: 2),
      );

      expect(info, isNotNull);
      expect(info!.sentenceKey, _sentenceKey2);
      expect(info.startOffset, expectedStart);
    });

    test('段落或句键不存在时不可定位', () {
      final content = _content();
      expect(
        locateVocabularyEntry(
          content: content,
          entry: _entry(paragraphKey: 'missing'),
        ),
        isNull,
      );
      expect(
        locateVocabularyEntry(
          content: content,
          entry: _entry(sentenceKey: 'missing'),
        ),
        isNull,
      );
    });

    test('原文匹配不到时不可定位', () {
      expect(
        locateVocabularyEntry(
          content: _content(),
          entry: _entry(selectedText: 'missing', startOffset: 0, endOffset: 0),
        ),
        isNull,
      );
    });
  });

  group('正文划线资格', () {
    test('只返回未掌握、版本当前、偏移与原文匹配的条目', () {
      final ranges = vocabularyUnderlineRanges(
        paragraphKey: _paragraphKey,
        paragraphText: _text,
        contentVersion: 'v2',
        entries: [
          _entry(id: 'valid'),
          _entry(id: 'mastered', status: VocabularyStatus.mastered),
          _entry(id: 'old-version', contentVersion: 'v1'),
          _entry(id: 'bad-range', startOffset: -1, endOffset: 3),
          _entry(id: 'wrong-text', normalizedText: 'other'),
          _entry(id: 'other-paragraph', paragraphKey: 'missing'),
        ],
      );

      expect(ranges, hasLength(1));
      expect(ranges.single.entry.id, 'valid');
      expect(ranges.single.start, 6);
      expect(ranges.single.end, 14);
    });

    test('重叠时先到先得并跳过后面的条目', () {
      final ranges = vocabularyUnderlineRanges(
        paragraphKey: _paragraphKey,
        paragraphText: _text,
        contentVersion: 'v2',
        entries: [
          _entry(id: 'first', startOffset: 6, endOffset: 14),
          _entry(
            id: 'overlap',
            selectedText: 'entence',
            startOffset: 7,
            endOffset: 14,
          ),
          _entry(
            id: 'leading',
            selectedText: 'First',
            startOffset: 0,
            endOffset: 5,
          ),
        ],
      );

      expect(ranges.map((range) => range.entry.id), ['leading', 'first']);
      expect(ranges.map((range) => range.start), [0, 6]);
    });
  });

  group('生词入口', () {
    test('定位成功返回带 entry 的 ExplanationController', () {
      final store = FakeExplanationStore();
      addTearDown(store.dispose);
      final entry = _entry();
      final opening = prepareVocabularyEntry(
        content: _content(),
        entry: entry,
        contentVersion: 'v2',
        aiRequest: AiRequestRunner(
          aiConfigRepository: FakeAiConfigRepository(),
          gateway: FakeAiGateway(),
        ),
        explanationStore: store,
      );

      expect(opening, isA<VocabularyEntryLocated>());
      final located = opening as VocabularyEntryLocated;
      addTearDown(located.controller.dispose);
      expect(located.controller.query.sentenceKey, _sentenceKey1);
      expect(located.controller.entry, same(entry));
    });

    test('无法定位返回 VocabularyEntryUnlocatable', () {
      final opening = prepareVocabularyEntry(
        content: _content(),
        entry: _entry(sentenceKey: 'missing'),
        contentVersion: 'v2',
        aiRequest: AiRequestRunner(
          aiConfigRepository: FakeAiConfigRepository(),
          gateway: FakeAiGateway(),
        ),
      );

      expect(opening, isA<VocabularyEntryUnlocatable>());
    });
  });
}
