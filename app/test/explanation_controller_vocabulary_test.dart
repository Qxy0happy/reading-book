import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/ai/ai_gateway.dart';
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

const _content =
    '词条原形：account for\n\n'
    '【本句语境释义】\n本句中表示“解释、说明”。';

Explanation _cached({String contentVersion = '2024-v1'}) => Explanation(
  id: 'cache-old',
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
  createdAt: 111,
  updatedAt: 111,
);

VocabularyEntry _vocabulary({
  VocabularyStatus status = VocabularyStatus.learning,
}) => VocabularyEntry(
  id: 'vocab-1',
  passageKey: _query.passageKey,
  sentenceKey: _query.sentenceKey,
  paragraphKey: _query.paragraphKey,
  selectedText: _query.selectedText,
  normalizedText: _query.normalizedText,
  startOffset: _query.startOffset,
  endOffset: _query.endOffset,
  status: status,
  contentVersion: '2024-v1',
  createdAt: 50,
  updatedAt: 50,
);

void main() {
  late FakeAiConfigRepository configRepository;
  late FakeAiGateway gateway;
  late FakeExplanationCacheRepository cacheRepository;
  late FakeVocabularyRepository vocabularyRepository;
  late ExplanationController controller;

  ExplanationController create({bool cachedOnly = false}) {
    controller = ExplanationController(
      query: _query,
      aiConfigRepository: configRepository,
      gateway: gateway,
      contentVersion: '2024-v1',
      cacheRepository: cacheRepository,
      vocabularyRepository: vocabularyRepository,
      cachedOnly: cachedOnly,
    );
    return controller;
  }

  Future<void> complete() async {
    gateway.lastStream.add(
      const AiStreamCompleted(
        content: _content,
        reasoning: '',
        modelName: 'deepseek-chat',
        reasoningDuration: Duration(milliseconds: 100),
      ),
    );
    await pumpEventQueue();
  }

  setUp(() {
    configRepository = FakeAiConfigRepository(active: _active());
    gateway = FakeAiGateway();
    cacheRepository = FakeExplanationCacheRepository();
    vocabularyRepository = FakeVocabularyRepository();
  });

  tearDown(() async {
    await cacheRepository.dispose();
    await vocabularyRepository.dispose();
  });

  group('星标时机', () {
    test('流式期间不可星标，完成后可加入生词本', () async {
      create();
      await controller.start();

      expect(controller.phase, ExplanationPhase.streaming);
      expect(controller.canStar, isFalse);

      await controller.toggleStar();
      expect(vocabularyRepository.entries, isEmpty);

      await complete();

      expect(controller.phase, ExplanationPhase.completed);
      expect(controller.canStar, isTrue);
      expect(controller.isStarred, isFalse);

      await controller.toggleStar();

      expect(controller.isStarred, isTrue);
      expect(controller.canStar, isTrue);
      final saved = vocabularyRepository.entries.single;
      expect(saved.passageKey, _query.passageKey);
      expect(saved.sentenceKey, _query.sentenceKey);
      expect(saved.paragraphKey, _query.paragraphKey);
      expect(saved.selectedText, _query.selectedText);
      expect(saved.normalizedText, _query.normalizedText);
      expect(saved.startOffset, _query.startOffset);
      expect(saved.endOffset, _query.endOffset);
      expect(saved.status, VocabularyStatus.learning);
      expect(saved.contentVersion, '2024-v1');

      await controller.toggleStar();

      expect(controller.isStarred, isFalse);
      expect(vocabularyRepository.entries, isEmpty);
    });

    test('缓存命中即使没有可用方案也可加入生词本', () async {
      configRepository.active = null;
      await cacheRepository.save(_cached());
      create();

      await controller.start();

      expect(controller.phase, ExplanationPhase.cacheHit);
      expect(controller.canStar, isTrue);
      expect(gateway.requests, isEmpty);

      await controller.toggleStar();
      expect(controller.isStarred, isTrue);
      expect(vocabularyRepository.entries, hasLength(1));
    });

    test('已存在的生词在缓存命中时显示实心星并可移除', () async {
      await vocabularyRepository.save(_vocabulary());
      await cacheRepository.save(_cached());
      create();

      await controller.start();

      expect(controller.phase, ExplanationPhase.cacheHit);
      expect(controller.isStarred, isTrue);
      expect(controller.canStar, isTrue);

      await controller.toggleStar();

      expect(controller.isStarred, isFalse);
      expect(vocabularyRepository.entries, isEmpty);
      expect(vocabularyRepository.removeCount, 1);
    });

    test('已掌握的生词仍视为已收藏，星标形态不随状态改变', () async {
      await vocabularyRepository.save(
        _vocabulary(status: VocabularyStatus.mastered),
      );
      await cacheRepository.save(_cached());
      create();

      await controller.start();

      expect(controller.phase, ExplanationPhase.cacheHit);
      expect(controller.isStarred, isTrue);
    });

    test('缓存缺失或版本不一致时不可星标', () async {
      await cacheRepository.save(_cached(contentVersion: '2023-v9'));
      create();

      await controller.start();
      gateway.lastStream.add(
        const AiContentDelta(
          _content,
          reasoningDuration: Duration(milliseconds: 100),
        ),
      );
      await pumpEventQueue();

      expect(controller.phase, ExplanationPhase.streaming);
      expect(controller.canStar, isFalse);

      controller.dispose();
    });

    test('starBusy 期间不能重复提交', () async {
      final gate = Completer<void>();
      vocabularyRepository.saveGate = gate.future;
      create();
      await controller.start();
      await complete();

      final first = controller.toggleStar();
      await pumpEventQueue();
      expect(controller.starBusy, isTrue);
      expect(controller.canStar, isFalse);

      await controller.toggleStar();
      expect(vocabularyRepository.saveCount, 1);

      gate.complete();
      await first;

      expect(controller.starBusy, isFalse);
      expect(controller.isStarred, isTrue);
      expect(vocabularyRepository.entries, hasLength(1));
    });
  });

  group('cachedOnly', () {
    test('缓存缺失时进入 stale 且不发起请求', () async {
      create(cachedOnly: true);

      await controller.start();

      expect(controller.phase, ExplanationPhase.stale);
      expect(controller.canStar, isFalse);
      expect(gateway.requests, isEmpty);
    });

    test('缓存版本不一致时进入 stale 且不发起请求', () async {
      await cacheRepository.save(_cached(contentVersion: '2023-v9'));
      create(cachedOnly: true);

      await controller.start();

      expect(controller.phase, ExplanationPhase.stale);
      expect(controller.explanation, isNull);
      expect(gateway.requests, isEmpty);
    });
  });
}
