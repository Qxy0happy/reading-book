import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/ai/ai_gateway.dart';
import 'package:readingbook/bootstrap.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/domain/repositories.dart';
import 'package:readingbook/library/library_screen.dart';
import 'package:readingbook/settings/settings_controller.dart';
import 'package:readingbook/shared/theme.dart';
import 'package:readingbook/vocabulary/vocabulary_screen.dart';

import 'fakes.dart';
import 'method_fixtures.dart';

const _passageA = '2024-A-T1';
const _passageB = '2023-A-T1';
const _passageC = '2022-A-T1';

const _textA = 'It accounted for the delay in the plan.';
const _textB = 'A brisk walk helps the mind.';
const _textC = 'Nothing here.';

const _paragraphA = '$_passageA-P01';
const _sentenceA = '$_passageA-P01-S01';
const _paragraphB = '$_passageB-P01';
const _sentenceB = '$_passageB-P01-S01';
const _paragraphC = '$_passageC-P01';
const _sentenceC = '$_passageC-P01-S01';

const _generatedContent =
    '词条原形：account\n\n'
    '【本句语境释义】\n新释义。';

PassageContent _content({
  required String passageKey,
  required int year,
  required String text,
  required String paragraphKey,
  required String sentenceKey,
}) => PassageContent(
  passage: Passage(
    key: passageKey,
    year: year,
    part: 'A',
    textNo: 1,
    titleZh: '篇目 $year',
    titleEn: null,
    sourceNote: null,
    wordCount: text.split(' ').length,
    partBType: null,
    displayOrder: 0,
  ),
  paragraphs: [
    Paragraph(
      key: paragraphKey,
      ordinal: 1,
      label: null,
      headingEn: null,
      headingZh: null,
      speaker: null,
      textEn: text,
      textZh: '译文。',
      translationSource: 'source',
      translationStatus: 'source',
    ),
  ],
  sentencesByParagraph: {
    paragraphKey: [
      Sentence(
        key: sentenceKey,
        ordinal: 1,
        textEn: text,
        textZh: '译文。',
        examNo: null,
      ),
    ],
  },
  gaps: const [],
  options: const [],
);

PassageContent _contentA() => _content(
  passageKey: _passageA,
  year: 2024,
  text: _textA,
  paragraphKey: _paragraphA,
  sentenceKey: _sentenceA,
);

PassageContent _contentB() => _content(
  passageKey: _passageB,
  year: 2023,
  text: _textB,
  paragraphKey: _paragraphB,
  sentenceKey: _sentenceB,
);

PassageContent _contentC() => _content(
  passageKey: _passageC,
  year: 2022,
  text: _textC,
  paragraphKey: _paragraphC,
  sentenceKey: _sentenceC,
);

class _MultiContentRepository implements ContentRepository {
  _MultiContentRepository(List<PassageContent> contents)
    : _byKey = {for (final content in contents) content.passage.key: content},
      _ordered = contents;

  final Map<String, PassageContent> _byKey;
  final List<PassageContent> _ordered;

  @override
  Future<List<Paper>> listPapers() async => [
    for (final content in _ordered)
      Paper(year: content.passage.year, code: 'english1'),
  ];

  @override
  Future<List<PassageSummary>> listPassages() async => [
    for (final content in _ordered)
      PassageSummary(
        key: content.passage.key,
        year: content.passage.year,
        part: content.passage.part,
        textNo: content.passage.textNo,
        titleZh: content.passage.titleZh,
        titleEn: content.passage.titleEn,
        wordCount: content.passage.wordCount,
        partBType: content.passage.partBType,
        displayOrder: content.passage.displayOrder,
      ),
  ];

  @override
  Future<PassageContent> loadPassage(String passageKey) async =>
      _byKey[passageKey]!;

  @override
  Future<String> readContentVersion() async => 'test';

  @override
  Future<List<MethodModule>> listMethodModules() async =>
      methodModulesFixture();

  @override
  Future<MethodModuleDetail> loadMethodModule(String moduleKey) async {
    final module = methodModulesFixture().firstWhere(
      (item) => item.key == moduleKey,
    );
    return methodModuleDetailFixture(module);
  }

  @override
  Future<DecisionWizard> loadDecisionWizard(String moduleKey) async =>
      decisionWizardFixture();
}

ActiveAiConfig _active() => const ActiveAiConfig(
  config: AiConfig(
    id: 'config-1',
    name: 'DeepSeek',
    baseUrl: 'https://api.deepseek.com',
    model: 'deepseek-chat',
    thinkingEffort: ThinkingEffort.low,
    isActive: true,
    createdAt: 1,
    updatedAt: 1,
  ),
  apiKey: 'sk-secret',
);

VocabularyEntry _entry({
  String id = 'vocab-1',
  String passageKey = _passageA,
  String paragraphKey = _paragraphA,
  String sentenceKey = _sentenceA,
  String selectedText = 'accounted',
  String? normalizedText,
  int? startOffset,
  int? endOffset,
  VocabularyStatus status = VocabularyStatus.learning,
  String contentVersion = 'test',
}) {
  final start = startOffset ?? _textA.indexOf(selectedText);
  return VocabularyEntry(
    id: id,
    passageKey: passageKey,
    paragraphKey: paragraphKey,
    sentenceKey: sentenceKey,
    selectedText: selectedText,
    normalizedText: normalizedText ?? selectedText.toLowerCase(),
    startOffset: start,
    endOffset: endOffset ?? start + selectedText.length,
    status: status,
    contentVersion: contentVersion,
    createdAt: 1,
    updatedAt: 1,
  );
}

VocabularyEntry _entryB() => _entry(
  id: 'vocab-b',
  passageKey: _passageB,
  paragraphKey: _paragraphB,
  sentenceKey: _sentenceB,
  selectedText: 'brisk',
);

Explanation _cacheFor(
  VocabularyEntry entry, {
  required String lemma,
  required String contextMeaning,
  String contentVersion = 'test',
}) => Explanation(
  id: 'cache-${entry.id}',
  passageKey: entry.passageKey,
  sentenceKey: entry.sentenceKey,
  paragraphKey: entry.paragraphKey,
  selectedText: entry.selectedText,
  normalizedText: entry.normalizedText,
  lemma: lemma,
  contextMeaning: contextMeaning,
  modelName: 'cached-model',
  thinkingEffort: ThinkingEffort.defaultEffort,
  contentVersion: contentVersion,
  createdAt: 1,
  updatedAt: 1,
);

void main() {
  late FakeExplanationStore store;
  late FakeAiConfigRepository aiConfigRepository;
  late FakeAiGateway gateway;
  late FakeProgressRepository progressRepository;
  late SettingsController settingsController;
  late AppDependencies dependencies;

  Future<void> setup({
    List<PassageContent>? contents,
    bool withActiveConfig = true,
  }) async {
    store = FakeExplanationStore();
    aiConfigRepository = FakeAiConfigRepository(
      active: withActiveConfig ? _active() : null,
    );
    gateway = FakeAiGateway();
    progressRepository = FakeProgressRepository();
    settingsController = SettingsController(progressRepository);
    await settingsController.load();
    dependencies = AppDependencies(
      contentRepository: _MultiContentRepository(
        contents ?? [_contentA(), _contentB(), _contentC()],
      ),
      progressRepository: progressRepository,
      settingsController: settingsController,
      contentVersion: 'test',
      aiConfigRepository: aiConfigRepository,
      explanationStore: store,
      questionChatRepository: FakeQuestionChatRepository(),
      aiGateway: gateway,
      dispose: () async {},
    );
    addTearDown(settingsController.dispose);
    addTearDown(progressRepository.dispose);
    addTearDown(store.dispose);
  }

  Future<void> pumpVocabulary(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(ReaderTheme.paper),
        home: VocabularyScreen(dependencies: dependencies),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder item(String id) => find.byKey(ValueKey('vocabulary-item-$id'));
  Finder staleLabel(String id) => find.byKey(ValueKey('vocabulary-stale-$id'));

  testWidgets('默认只显示未掌握条目，并展示原形、摘要、来源与状态', (tester) async {
    await setup();
    final learning = _entry();
    final mastered = _entryB().copyWith(status: VocabularyStatus.mastered);
    await store.addVocabulary(learning);
    await store.addVocabulary(mastered);
    await store.saveGenerated(
      _cacheFor(learning, lemma: 'account for', contextMeaning: '本句表示解释。'),
    );
    await store.saveGenerated(
      _cacheFor(mastered, lemma: 'brisk', contextMeaning: '轻快的。'),
    );

    await pumpVocabulary(tester);

    expect(item(learning.id), findsOneWidget);
    expect(item(mastered.id), findsNothing);
    expect(find.text('account for'), findsOneWidget);
    expect(find.text('本句表示解释。'), findsOneWidget);
    expect(find.text('2024 · Part A · Text 1'), findsOneWidget);
    expect(
      find.descendant(of: item(learning.id), matching: find.text('未掌握')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('vocabulary-filter-mastered')));
    await tester.pumpAndSettle();
    expect(item(learning.id), findsNothing);
    expect(item(mastered.id), findsOneWidget);
    expect(
      find.descendant(of: item(mastered.id), matching: find.text('已掌握')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('vocabulary-filter-all')));
    await tester.pumpAndSettle();
    expect(item(learning.id), findsOneWidget);
    expect(item(mastered.id), findsOneWidget);
  });

  testWidgets('搜索覆盖原形、查询词与语境摘要且忽略大小写', (tester) async {
    await setup();
    final a = _entry();
    final b = _entryB();
    await store.addVocabulary(a);
    await store.addVocabulary(b);
    await store.saveGenerated(
      _cacheFor(a, lemma: 'account for', contextMeaning: '表示“解释”。'),
    );
    await store.saveGenerated(
      _cacheFor(b, lemma: 'brisk', contextMeaning: '轻快的。'),
    );
    await pumpVocabulary(tester);
    await tester.tap(find.byKey(const ValueKey('vocabulary-filter-all')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('vocabulary-search')),
      'ACCOUNT',
    );
    await tester.pumpAndSettle();
    expect(item(a.id), findsOneWidget);
    expect(item(b.id), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('vocabulary-search')),
      '解释',
    );
    await tester.pumpAndSettle();
    expect(item(a.id), findsOneWidget);
    expect(item(b.id), findsNothing);

    await tester.enterText(
      find.byKey(const ValueKey('vocabulary-search')),
      'BRISK',
    );
    await tester.pumpAndSettle();
    expect(item(a.id), findsNothing);
    expect(item(b.id), findsOneWidget);
  });

  testWidgets('篇目筛选只列出有生词的篇目并过滤列表', (tester) async {
    await setup();
    final a = _entry();
    final b = _entryB();
    await store.addVocabulary(a);
    await store.addVocabulary(b);
    await store.saveGenerated(
      _cacheFor(a, lemma: 'account for', contextMeaning: '解释。'),
    );
    await store.saveGenerated(
      _cacheFor(b, lemma: 'brisk', contextMeaning: '轻快的。'),
    );
    await pumpVocabulary(tester);

    await tester.tap(find.byKey(const ValueKey('vocabulary-passage-filter')));
    await tester.pumpAndSettle();

    expect(find.text('2022 · Part A · Text 1'), findsNothing);
    await tester.tap(find.text('2023 · Part A · Text 1').last);
    await tester.pumpAndSettle();

    expect(item(a.id), findsNothing);
    expect(item(b.id), findsOneWidget);
  });

  testWidgets('标记已掌握后条目离开默认列表，取消后恢复', (tester) async {
    await setup();
    final a = _entry();
    await store.addVocabulary(a);
    await store.saveGenerated(
      _cacheFor(a, lemma: 'account for', contextMeaning: '解释。'),
    );
    await pumpVocabulary(tester);

    await tester.tap(
      find.descendant(of: item(a.id), matching: find.byTooltip('标记已掌握')),
    );
    await tester.pumpAndSettle();

    expect(store.entries.single.status, VocabularyStatus.mastered);
    expect(item(a.id), findsNothing);

    await tester.tap(find.byKey(const ValueKey('vocabulary-filter-mastered')));
    await tester.pumpAndSettle();
    expect(item(a.id), findsOneWidget);

    await tester.tap(
      find.descendant(of: item(a.id), matching: find.byTooltip('取消已掌握')),
    );
    await tester.pumpAndSettle();
    expect(store.entries.single.status, VocabularyStatus.learning);

    await tester.tap(find.byKey(const ValueKey('vocabulary-filter-learning')));
    await tester.pumpAndSettle();
    expect(item(a.id), findsOneWidget);
  });

  testWidgets('内容版本变化与缓存缺失分别展示过期和失效标签', (tester) async {
    await setup();
    final missing = _entry();
    final outdated = _entry(
      id: 'vocab-old',
      selectedText: 'delay',
      contentVersion: 'old',
    );
    await store.addVocabulary(missing);
    await store.addVocabulary(outdated);
    await store.saveGenerated(
      _cacheFor(
        outdated,
        lemma: 'delay',
        contextMeaning: '旧释义。',
        contentVersion: 'old',
      ),
    );
    await pumpVocabulary(tester);

    expect(staleLabel(missing.id), findsOneWidget);
    expect(
      find.descendant(of: item(missing.id), matching: find.text('缓存已失效')),
      findsOneWidget,
    );
    expect(staleLabel(outdated.id), findsOneWidget);
    expect(
      find.descendant(of: item(outdated.id), matching: find.text('内容已更新')),
      findsOneWidget,
    );
  });

  testWidgets('句键不存在时提示回到正文且不打开弹层', (tester) async {
    await setup();
    final a = _entry(sentenceKey: '$_passageA-P01-S99');
    await store.addVocabulary(a);
    await store.saveGenerated(
      _cacheFor(a, lemma: 'account for', contextMeaning: '解释。'),
    );
    await pumpVocabulary(tester);

    await tester.tap(item(a.id));
    await tester.pumpAndSettle();

    expect(find.text('原文无法定位，请回到正文重新查询'), findsOneWidget);
    expect(find.byKey(const ValueKey('explanation-sheet')), findsNothing);
    expect(gateway.requests, isEmpty);
  });

  testWidgets('stale 生词显示实心星，移除后列表实时更新', (tester) async {
    await setup();
    final a = _entry();
    await store.addVocabulary(a);
    await pumpVocabulary(tester);
    expect(item(a.id), findsOneWidget);

    await tester.tap(item(a.id));
    await tester.pumpAndSettle();

    final star = find.byKey(const ValueKey('explanation-star'));
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(tester.widget<IconButton>(star).onPressed, isNotNull);

    await tester.tap(star);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.star_border), findsOneWidget);
    expect(store.entries, isEmpty);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    expect(item(a.id), findsNothing);
  });

  testWidgets('点击条目打开同一释义弹层并命中缓存', (tester) async {
    await setup();
    final a = _entry();
    await store.addVocabulary(a);
    await store.saveGenerated(
      _cacheFor(a, lemma: 'account for', contextMeaning: '本句表示解释。'),
    );
    await pumpVocabulary(tester);

    await tester.tap(item(a.id));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('explanation-sheet')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('explanation-sheet')),
        matching: find.text('本句表示解释。'),
      ),
      findsOneWidget,
    );
    expect(gateway.requests, isEmpty);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('点击缓存缺失条目打开弹层显示缓存已失效', (tester) async {
    await setup();
    final a = _entry();
    await store.addVocabulary(a);
    await pumpVocabulary(tester);

    await tester.tap(item(a.id));
    await tester.pumpAndSettle();

    final sheet = find.byKey(const ValueKey('explanation-sheet'));
    expect(sheet, findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('缓存已失效')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('explanation-stale-regenerate')),
          )
          .onPressed,
      isNotNull,
    );
    expect(gateway.requests, isEmpty);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('从生词本重新生成会更新缓存、偏移与内容版本', (tester) async {
    await setup();
    final outdated = _entry(
      selectedText: 'accounted',
      contentVersion: 'old',
      startOffset: 0,
      endOffset: 0,
    );
    await store.addVocabulary(outdated);
    await store.saveGenerated(
      _cacheFor(
        outdated,
        lemma: 'account',
        contextMeaning: '旧释义。',
        contentVersion: 'old',
      ),
    );
    await pumpVocabulary(tester);
    expect(staleLabel(outdated.id), findsOneWidget);

    await tester.tap(item(outdated.id));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('explanation-stale')), findsOneWidget);
    expect(find.text('内容已更新'), findsWidgets);

    await tester.tap(
      find.byKey(const ValueKey('explanation-stale-regenerate')),
    );
    await tester.pump();
    gateway.lastStream.add(
      const AiStreamCompleted(
        content: _generatedContent,
        reasoning: '',
        modelName: 'deepseek-chat',
        reasoningDuration: Duration(milliseconds: 100),
      ),
    );
    await tester.pumpAndSettle();

    final cached = store.caches.single;
    expect(cached.contentVersion, 'test');
    expect(cached.contextMeaning, '新释义。');
    final updated = store.entries.single;
    expect(updated.contentVersion, 'test');
    expect(updated.startOffset, _textA.indexOf('accounted'));
    expect(updated.endOffset, _textA.indexOf('accounted') + 'accounted'.length);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('目录页 AppBar 生词本入口可进入生词本', (tester) async {
    await setup();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(ReaderTheme.paper),
        home: LibraryScreen(dependencies: dependencies),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('生词本'));
    await tester.pumpAndSettle();

    expect(find.byType(VocabularyScreen), findsOneWidget);
  });

  testWidgets('目录页展示中文篇目标题', (tester) async {
    await setup();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(ReaderTheme.paper),
        home: LibraryScreen(dependencies: dependencies),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('篇目 2024'), findsOneWidget);
    expect(find.text('篇目 2023'), findsOneWidget);
  });
}
