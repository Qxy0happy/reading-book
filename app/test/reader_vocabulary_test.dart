import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/bootstrap.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/reader/reader_controller.dart';
import 'package:readingbook/reader/reader_screen.dart';
import 'package:readingbook/reader/text_selection.dart';
import 'package:readingbook/reader/widgets/passage_reader.dart';
import 'package:readingbook/settings/settings_controller.dart';
import 'package:readingbook/shared/theme.dart';

import 'fakes.dart';

const _text = 'First sentence here. Second sentence follows now.';
const _firstSentence = 'First sentence here.';
const _secondSentence = 'Second sentence follows now.';

Paragraph _paragraph() => const Paragraph(
  key: 'P01',
  ordinal: 1,
  label: null,
  headingEn: null,
  headingZh: null,
  speaker: null,
  textEn: _text,
  textZh: '第一句。第二句。',
  translationSource: 'source',
  translationStatus: 'source',
);

List<Sentence> _sentences() => const [
  Sentence(
    key: 'S01',
    ordinal: 1,
    textEn: _firstSentence,
    textZh: '第一句。',
    examNo: null,
  ),
  Sentence(
    key: 'S02',
    ordinal: 2,
    textEn: _secondSentence,
    textZh: '第二句。',
    examNo: null,
  ),
];

ParagraphSelectionMapper _mapper() => ParagraphSelectionMapper.build(
  passageKey: 'passage',
  paragraph: _paragraph(),
  sentences: _sentences(),
);

VocabularyEntry _entry({
  String id = 'vocab-1',
  String selectedText = 'sentence',
  String normalizedText = 'sentence',
  int? startOffset,
  int? endOffset,
  VocabularyStatus status = VocabularyStatus.learning,
  String contentVersion = 'v1',
}) {
  final start = startOffset ?? _text.indexOf(selectedText);
  return VocabularyEntry(
    id: id,
    passageKey: 'passage',
    sentenceKey: start >= _secondSentenceStart ? 'S02' : 'S01',
    paragraphKey: 'P01',
    selectedText: selectedText,
    normalizedText: normalizedText,
    startOffset: start,
    endOffset: endOffset ?? start + selectedText.length,
    status: status,
    contentVersion: contentVersion,
    createdAt: 100,
    updatedAt: 100,
  );
}

const int _secondSentenceStart = _firstSentence.length + 1;

List<TextSpan> _underlinedSpans(WidgetTester tester) {
  final selectable = tester.widget<SelectableText>(find.byType(SelectableText));
  final result = <TextSpan>[];
  void walk(InlineSpan span) {
    if (span is! TextSpan) return;
    if (span.recognizer != null &&
        span.style?.decoration == TextDecoration.underline) {
      result.add(span);
    }
    for (final child in span.children ?? const <InlineSpan>[]) {
      walk(child);
    }
  }

  walk(selectable.textSpan!);
  return result;
}

Future<void> _pumpBlock(
  WidgetTester tester, {
  required List<VocabularyEntry> entries,
  String contentVersion = 'v1',
  ValueChanged<VocabularyEntry>? onVocabularyTap,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(ReaderTheme.paper),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ParagraphBlock(
            paragraph: _paragraph(),
            selectionMapper: _mapper(),
            expanded: false,
            settings: ReaderSettings.defaults,
            onExplain: (_) {},
            onToggleTranslation: () {},
            vocabularyEntries: entries,
            contentVersion: contentVersion,
            onVocabularyTap: onVocabularyTap,
          ),
        ),
      ),
    ),
  );
}

Future<void> _tapOccurrence(
  WidgetTester tester, {
  required String text,
  required String word,
  int occurrence = 0,
}) async {
  final state = tester.state<EditableTextState>(find.byType(EditableText));
  final render = state.renderEditable;
  var index = -1;
  for (var cursor = 0; cursor <= occurrence; cursor++) {
    index = text.indexOf(word, index + 1);
  }
  final startRect = render.getLocalRectForCaret(TextPosition(offset: index));
  final endRect = render.getLocalRectForCaret(
    TextPosition(offset: index + word.length),
  );
  final position = startRect.center.dy == endRect.center.dy
      ? Offset(
          (startRect.center.dx + endRect.center.dx) / 2,
          startRect.center.dy,
        )
      : startRect.center;
  await tester.tapAt(render.localToGlobal(position));
  await tester.pumpAndSettle();
}

void main() {
  group('ParagraphBlock 下划线', () {
    testWidgets('只在收藏的精确出现位置画虚线下划线，同词其他出现处不标', (tester) async {
      final firstStart = _text.indexOf('sentence');
      await _pumpBlock(
        tester,
        entries: [_entry(startOffset: firstStart, endOffset: firstStart + 8)],
      );

      final spans = _underlinedSpans(tester);
      expect(spans, hasLength(1));
      expect(spans.single.text, 'sentence');
      expect(spans.single.style?.decorationStyle, TextDecorationStyle.dashed);
      expect(spans.single.style?.decorationColor?.a, lessThan(1));
      expect(spans.single.recognizer, isA<TapGestureRecognizer>());

      final root = tester
          .widget<SelectableText>(find.byType(SelectableText))
          .textSpan!;
      final allText = root.toPlainText();
      expect(allText, _text);
      expect(allText.split('sentence'), hasLength(3));
    });

    testWidgets('点击下划线触发对应生词回调', (tester) async {
      VocabularyEntry? tapped;
      final firstStart = _text.indexOf('sentence');
      await _pumpBlock(
        tester,
        entries: [_entry(startOffset: firstStart, endOffset: firstStart + 8)],
        onVocabularyTap: (entry) => tapped = entry,
      );

      await _tapOccurrence(tester, text: _text, word: 'sentence');

      expect(tapped, isNotNull);
      expect(tapped!.startOffset, firstStart);
    });

    testWidgets('已掌握、版本不一致和偏移无效的生词都不画下划线', (tester) async {
      final firstStart = _text.indexOf('sentence');
      await _pumpBlock(
        tester,
        entries: [
          _entry(status: VocabularyStatus.mastered),
          _entry(id: 'vocab-old', contentVersion: 'v0'),
          _entry(
            id: 'vocab-bad',
            startOffset: firstStart,
            endOffset: _text.length + 5,
          ),
          _entry(
            id: 'vocab-mismatch',
            selectedText: 'First',
            normalizedText: 'different',
            startOffset: 0,
            endOffset: 5,
          ),
        ],
      );

      expect(_underlinedSpans(tester), isEmpty);
    });

    testWidgets('仓库删除条目后重建不再画下划线', (tester) async {
      final firstStart = _text.indexOf('sentence');
      await _pumpBlock(
        tester,
        entries: [_entry(startOffset: firstStart, endOffset: firstStart + 8)],
      );
      expect(_underlinedSpans(tester), hasLength(1));

      await _pumpBlock(tester, entries: const []);
      expect(_underlinedSpans(tester), isEmpty);
    });
  });

  group('ReaderController 生词定位', () {
    late FakeProgressRepository progressRepository;
    late SettingsController settingsController;
    late ReaderController controller;

    setUp(() async {
      progressRepository = FakeProgressRepository();
      settingsController = SettingsController(progressRepository);
      await settingsController.load();
      controller = ReaderController(
        contentRepository: FakeContentRepository(_sampleContent()),
        progressRepository: progressRepository,
        settingsController: settingsController,
        passageKey: _passageKey,
      );
      await controller.load();
    });

    tearDown(() async {
      controller.dispose();
      settingsController.dispose();
      await progressRepository.dispose();
    });

    test('优先用条目偏移定位，偏移失效时回退到原文查找', () async {
      final offsetEntry = VocabularyEntry(
        id: 'vocab-1',
        passageKey: _passageKey,
        sentenceKey: '$_passageKey-P01-S01',
        paragraphKey: '$_passageKey-P01',
        selectedText: 'English',
        normalizedText: 'english',
        startOffset: 6,
        endOffset: 13,
        status: VocabularyStatus.learning,
        contentVersion: 'test',
        createdAt: 1,
        updatedAt: 1,
      );
      final offsetInfo = controller.selectionInfoForEntry(offsetEntry);
      expect(offsetInfo, isNotNull);
      expect(offsetInfo!.selectedText, 'English');
      expect(offsetInfo.sentenceKey, '$_passageKey-P01-S01');
      expect(offsetInfo.startOffset, 6);

      final fallbackEntry = offsetEntry.copyWith(
        id: 'vocab-2',
        startOffset: -1,
        endOffset: 3,
      );
      final fallbackInfo = controller.selectionInfoForEntry(fallbackEntry);
      expect(fallbackInfo, isNotNull);
      expect(fallbackInfo!.selectedText, 'English');
      expect(fallbackInfo.startOffset, 6);
    });

    test('偏移失效时按句键回退，不会取到前一句的同词', () async {
      final localProgress = FakeProgressRepository();
      final localSettings = SettingsController(localProgress);
      await localSettings.load();
      final local = ReaderController(
        contentRepository: FakeContentRepository(_twoSentenceContent()),
        progressRepository: localProgress,
        settingsController: localSettings,
        passageKey: _passageKey,
      );
      await local.load();

      final entry = VocabularyEntry(
        id: 'vocab-second-sentence',
        passageKey: _passageKey,
        sentenceKey: '$_passageKey-P01-S02',
        paragraphKey: '$_passageKey-P01',
        selectedText: 'sentence',
        normalizedText: 'sentence',
        startOffset: 0,
        endOffset: 2,
        status: VocabularyStatus.learning,
        contentVersion: 'test',
        createdAt: 1,
        updatedAt: 1,
      );

      final info = local.selectionInfoForEntry(entry);
      expect(info, isNotNull);
      expect(info!.sentenceKey, '$_passageKey-P01-S02');
      expect(info.startOffset, _text.indexOf('sentence', _secondSentenceStart));

      local.dispose();
      localSettings.dispose();
      await localProgress.dispose();
    });
  });

  group('ReaderScreen 生词联动', () {
    late FakeVocabularyRepository vocabularyRepository;
    late FakeExplanationCacheRepository cacheRepository;
    late FakeAiGateway gateway;

    setUp(() {
      vocabularyRepository = FakeVocabularyRepository();
      cacheRepository = FakeExplanationCacheRepository();
      gateway = FakeAiGateway();
    });

    tearDown(() async {
      await vocabularyRepository.dispose();
      await cacheRepository.dispose();
    });

    Future<void> pumpReader(WidgetTester tester) async {
      final progressRepository = FakeProgressRepository();
      final settingsController = SettingsController(progressRepository);
      await settingsController.load();
      addTearDown(settingsController.dispose);
      addTearDown(progressRepository.dispose);
      final dependencies = AppDependencies(
        contentRepository: FakeContentRepository(_sampleContent()),
        progressRepository: progressRepository,
        settingsController: settingsController,
        contentVersion: 'test',
        aiConfigRepository: FakeAiConfigRepository(),
        explanationCacheRepository: cacheRepository,
        vocabularyRepository: vocabularyRepository,
        questionChatRepository: FakeQuestionChatRepository(),
        aiGateway: gateway,
        dispose: () async {},
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(ReaderTheme.paper),
          home: ReaderScreen(
            dependencies: dependencies,
            passageKey: _passageKey,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('点击下划线打开缓存释义且不发起新请求', (tester) async {
      await vocabularyRepository.save(_screenEntry());
      await cacheRepository.save(_screenExplanation());
      await pumpReader(tester);

      expect(_underlinedSpans(tester), hasLength(1));

      await _tapOccurrence(
        tester,
        text: 'First English paragraph.',
        word: 'English',
      );

      expect(find.byKey(const ValueKey('explanation-sheet')), findsOneWidget);
      expect(find.text('旧释义。'), findsOneWidget);
      expect(gateway.requests, isEmpty);

      await tester.tap(find.byTooltip('关闭'));
      await tester.pumpAndSettle();
    });

    testWidgets('注销生词后下划线实时消失', (tester) async {
      await vocabularyRepository.save(_screenEntry());
      await cacheRepository.save(_screenExplanation());
      await pumpReader(tester);
      expect(_underlinedSpans(tester), hasLength(1));

      await vocabularyRepository.remove(
        ExplanationKey(
          passageKey: _passageKey,
          sentenceKey: '$_passageKey-P01-S01',
          normalizedText: 'english',
        ),
      );
      await tester.pumpAndSettle();

      expect(_underlinedSpans(tester), isEmpty);
    });

    testWidgets('标记已掌握后正文下划线实时消失，取消后恢复', (tester) async {
      await vocabularyRepository.save(_screenEntry());
      await cacheRepository.save(_screenExplanation());
      await pumpReader(tester);
      expect(_underlinedSpans(tester), hasLength(1));

      await vocabularyRepository.setStatus(
        key: ExplanationKey(
          passageKey: _passageKey,
          sentenceKey: '$_passageKey-P01-S01',
          normalizedText: 'english',
        ),
        status: VocabularyStatus.mastered,
      );
      await tester.pumpAndSettle();
      expect(_underlinedSpans(tester), isEmpty);

      await vocabularyRepository.setStatus(
        key: ExplanationKey(
          passageKey: _passageKey,
          sentenceKey: '$_passageKey-P01-S01',
          normalizedText: 'english',
        ),
        status: VocabularyStatus.learning,
      );
      await tester.pumpAndSettle();
      expect(_underlinedSpans(tester), hasLength(1));
    });

    testWidgets('已掌握与内容版本不一致的生词不显示下划线', (tester) async {
      await vocabularyRepository.save(
        _screenEntry(status: VocabularyStatus.mastered),
      );
      await pumpReader(tester);
      expect(_underlinedSpans(tester), isEmpty);

      vocabularyRepository.entries.clear();
      await vocabularyRepository.save(_screenEntry(contentVersion: 'old'));
      await tester.pumpAndSettle();
      expect(_underlinedSpans(tester), isEmpty);
    });
  });
}

const _passageKey = '2024-A-T1';

PassageContent _sampleContent() {
  const paragraph = Paragraph(
    key: '2024-A-T1-P01',
    ordinal: 1,
    label: null,
    headingEn: null,
    headingZh: null,
    speaker: null,
    textEn: 'First English paragraph.',
    textZh: '第一段译文。',
    translationSource: 'source',
    translationStatus: 'source',
  );
  return const PassageContent(
    passage: Passage(
      key: _passageKey,
      year: 2024,
      part: 'A',
      textNo: 1,
      titleZh: '测试文章',
      titleEn: 'A Test Article',
      sourceNote: 'Test source',
      wordCount: 3,
      partBType: null,
      displayOrder: 1,
    ),
    paragraphs: [paragraph],
    sentencesByParagraph: {
      '2024-A-T1-P01': [
        Sentence(
          key: '2024-A-T1-P01-S01',
          ordinal: 1,
          textEn: 'First English paragraph.',
          textZh: '第一段译文。',
          examNo: null,
        ),
      ],
    },
    gaps: [],
    options: [],
  );
}

PassageContent _twoSentenceContent() {
  return const PassageContent(
    passage: Passage(
      key: _passageKey,
      year: 2024,
      part: 'A',
      textNo: 1,
      titleZh: '测试文章',
      titleEn: 'A Test Article',
      sourceNote: 'Test source',
      wordCount: 8,
      partBType: null,
      displayOrder: 1,
    ),
    paragraphs: [
      Paragraph(
        key: '2024-A-T1-P01',
        ordinal: 1,
        label: null,
        headingEn: null,
        headingZh: null,
        speaker: null,
        textEn: _text,
        textZh: '第一句。第二句。',
        translationSource: 'source',
        translationStatus: 'source',
      ),
    ],
    sentencesByParagraph: {
      '2024-A-T1-P01': [
        Sentence(
          key: '2024-A-T1-P01-S01',
          ordinal: 1,
          textEn: _firstSentence,
          textZh: '第一句。',
          examNo: null,
        ),
        Sentence(
          key: '2024-A-T1-P01-S02',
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
}

VocabularyEntry _screenEntry({
  VocabularyStatus status = VocabularyStatus.learning,
  String contentVersion = 'test',
}) => VocabularyEntry(
  id: 'vocab-screen',
  passageKey: _passageKey,
  sentenceKey: '$_passageKey-P01-S01',
  paragraphKey: '$_passageKey-P01',
  selectedText: 'English',
  normalizedText: 'english',
  startOffset: 6,
  endOffset: 13,
  status: status,
  contentVersion: contentVersion,
  createdAt: 1,
  updatedAt: 1,
);

Explanation _screenExplanation() => Explanation(
  id: 'cache-screen',
  passageKey: _passageKey,
  sentenceKey: '$_passageKey-P01-S01',
  paragraphKey: '$_passageKey-P01',
  selectedText: 'English',
  normalizedText: 'english',
  lemma: 'English',
  contextMeaning: '旧释义。',
  modelName: 'cached-model',
  thinkingEffort: ThinkingEffort.defaultEffort,
  contentVersion: 'test',
  createdAt: 1,
  updatedAt: 1,
);
