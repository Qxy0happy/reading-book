import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/ai/ai_request.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/reader/explanation_controller.dart';
import 'package:readingbook/reader/text_selection.dart';

import 'fakes.dart';

const _query = TextSelectionInfo(
  passageKey: '2024-A-T1',
  paragraphKey: '2024-A-T1-P01',
  sentenceKey: '2024-A-T1-P01-S01',
  selectedText: 'Accounted for',
  normalizedText: 'accounted for',
  startOffset: 4,
  endOffset: 17,
  sentenceText: 'It accounted for the delay in the plan.',
  sentenceTranslation: '它解释了计划中的延误。',
  paragraphText: 'It accounted for the delay in the plan.',
);

const _generated =
    '词条原形：account for\n\n'
    '【本句语境释义】\n新释义。';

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

Explanation _cached({String contentVersion = 'v1'}) => Explanation(
  id: 'cache-1',
  passageKey: _query.passageKey,
  sentenceKey: _query.sentenceKey,
  paragraphKey: _query.paragraphKey,
  selectedText: _query.selectedText,
  normalizedText: _query.normalizedText,
  lemma: 'account for',
  contextMeaning: '旧释义。',
  modelName: 'cached-model',
  thinkingEffort: ThinkingEffort.high,
  contentVersion: contentVersion,
  createdAt: 1,
  updatedAt: 1,
);

VocabularyEntry _entry({
  String contentVersion = 'v1',
  int startOffset = 4,
  int endOffset = 17,
}) => VocabularyEntry(
  id: 'vocab-1',
  passageKey: _query.passageKey,
  sentenceKey: _query.sentenceKey,
  paragraphKey: _query.paragraphKey,
  selectedText: _query.selectedText,
  normalizedText: _query.normalizedText,
  startOffset: startOffset,
  endOffset: endOffset,
  status: VocabularyStatus.learning,
  contentVersion: contentVersion,
  createdAt: 1,
  updatedAt: 1,
);

void main() {
  late FakeAiConfigRepository configRepository;
  late FakeAiGateway gateway;
  late FakeExplanationStore store;

  setUp(() {
    configRepository = FakeAiConfigRepository(active: _active());
    gateway = FakeAiGateway();
    store = FakeExplanationStore();
  });

  tearDown(() async {
    await store.dispose();
  });

  ExplanationController create({
    VocabularyEntry? entry,
    TextSelectionInfo query = _query,
  }) => ExplanationController(
    query: query,
    aiRequest: AiRequestRunner(
      aiConfigRepository: configRepository,
      gateway: gateway,
    ),
    contentVersion: 'v2',
    explanationStore: store,
    entry: entry,
  );

  group('生词本 entry 模式', () {
    test('缓存缺失进入 stale 并提示缓存已失效，不自动请求', () async {
      final controller = create(entry: _entry(contentVersion: 'v2'));
      await controller.start();

      expect(controller.phase, ExplanationPhase.stale);
      expect(controller.errorMessage, '缓存已失效');
      expect(controller.hasUsableConfig, isTrue);
      expect(controller.canRegenerate, isTrue);
      expect(gateway.requests, isEmpty);
      controller.dispose();
    });

    test('缓存版本不一致进入 stale 并提示内容已更新', () async {
      await store.saveGenerated(_cached());
      final controller = create(entry: _entry());
      await controller.start();

      expect(controller.phase, ExplanationPhase.stale);
      expect(controller.errorMessage, '内容已更新');
      expect(controller.explanation, isNull);
      expect(controller.canRegenerate, isTrue);
      expect(gateway.requests, isEmpty);
      controller.dispose();
    });

    test('缓存版本一致直接命中且仍可重新生成', () async {
      await store.saveGenerated(_cached(contentVersion: 'v2'));
      final controller = create(entry: _entry(contentVersion: 'v2'));
      await controller.start();

      expect(controller.phase, ExplanationPhase.cacheHit);
      expect(controller.explanation?.contextMeaning, '旧释义。');
      expect(controller.canRegenerate, isTrue);
      expect(gateway.requests, isEmpty);
      controller.dispose();
    });

    test('条目版本落后但缓存版本当前仍进入 stale 并提示内容已更新', () async {
      await store.saveGenerated(_cached(contentVersion: 'v2'));
      final controller = create(entry: _entry(contentVersion: 'v1'));
      await controller.start();

      expect(controller.phase, ExplanationPhase.stale);
      expect(controller.errorMessage, '内容已更新');
      expect(controller.explanation, isNull);
      expect(controller.canRegenerate, isTrue);
      expect(gateway.requests, isEmpty);
      controller.dispose();
    });

    test('stale 生词显示实心星并可移出生词本', () async {
      final entry = _entry();
      await store.addVocabulary(entry);
      final controller = create(entry: entry);
      await controller.start();

      expect(controller.phase, ExplanationPhase.stale);
      expect(controller.explanation, isNull);
      expect(controller.isStarred, isTrue);
      expect(controller.canStar, isTrue);

      await controller.toggleStar();

      expect(controller.isStarred, isFalse);
      expect(controller.canStar, isFalse);
      expect(store.entries, isEmpty);
      expect(store.removeCount, 1);
      controller.dispose();
    });

    test('没有可用方案时 stale 不可重新生成', () async {
      configRepository.active = null;
      final controller = create(entry: _entry());
      await controller.start();

      expect(controller.phase, ExplanationPhase.stale);
      expect(controller.hasUsableConfig, isFalse);
      expect(controller.canRegenerate, isFalse);
      controller.dispose();
    });

    test('句键为空时不可重新生成', () async {
      const query = TextSelectionInfo(
        passageKey: 'p',
        paragraphKey: 'p-P01',
        sentenceKey: '',
        selectedText: 'word',
        normalizedText: 'word',
        startOffset: 0,
        endOffset: 4,
        sentenceText: 'word',
        sentenceTranslation: null,
        paragraphText: 'word',
      );
      final controller = create(entry: _entry(), query: query);
      await controller.start();

      expect(controller.phase, ExplanationPhase.stale);
      expect(controller.canRegenerate, isFalse);
      controller.dispose();
    });

    test('重新生成成功后写缓存并更新生词偏移与内容版本', () async {
      await store.saveGenerated(_cached());
      final entry = _entry(startOffset: 0, endOffset: 0);
      await store.addVocabulary(entry);
      final controller = create(entry: entry);
      await controller.start();
      expect(controller.phase, ExplanationPhase.stale);

      await controller.regenerate();
      gateway.lastStream.add(
        const AiStreamCompleted(
          content: _generated,
          reasoning: '',
          modelName: 'deepseek-chat',
          reasoningDuration: Duration(milliseconds: 100),
        ),
      );
      await pumpEventQueue();

      expect(controller.phase, ExplanationPhase.completed);
      expect(store.caches.single.contentVersion, 'v2');
      expect(store.caches.single.contextMeaning, '新释义。');

      final updated = store.entries.single;
      expect(updated.id, 'vocab-1');
      expect(updated.contentVersion, 'v2');
      expect(updated.startOffset, _query.startOffset);
      expect(updated.endOffset, _query.endOffset);
      expect(updated.selectedText, _query.selectedText);
      expect(updated.normalizedText, _query.normalizedText);
      controller.dispose();
    });
  });
}
