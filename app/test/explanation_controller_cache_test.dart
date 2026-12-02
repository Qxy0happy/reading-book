import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/ai/ai_gateway.dart';
import 'package:readingbook/ai/ai_protocol.dart';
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
  startOffset: 0,
  endOffset: 13,
  sentenceText: 'Accounted for the delay, the plan changed.',
  sentenceTranslation: '考虑到延误，计划改变了。',
  paragraphText: 'Accounted for the delay, the plan changed.',
);

ActiveAiConfig _active({String model = 'deepseek-chat'}) => ActiveAiConfig(
  config: AiConfig(
    id: 'config-1',
    name: 'DeepSeek',
    baseUrl: 'https://api.deepseek.com',
    model: model,
    thinkingEffort: ThinkingEffort.low,
    isActive: true,
    createdAt: 1,
    updatedAt: 1,
  ),
  apiKey: 'sk-secret',
);

const _content =
    '词条原形：account for\n\n'
    '【本句语境释义】\n本句中表示“解释、说明”。\n\n'
    '【常用用法】\naccount for the delay';

const _reasoning = '先理解句子，再确定词义。';

Explanation _cached({
  String id = 'cache-old',
  String contextMeaning = '旧释义。',
  String modelName = 'cached-model',
  String contentVersion = '2024-v1',
  int createdAt = 111,
}) => Explanation(
  id: id,
  passageKey: _query.passageKey,
  sentenceKey: _query.sentenceKey,
  paragraphKey: _query.paragraphKey,
  selectedText: _query.selectedText,
  normalizedText: _query.normalizedText,
  lemma: 'account for',
  contextMeaning: contextMeaning,
  reasoning: _reasoning,
  reasoningMs: 2500,
  modelName: modelName,
  thinkingEffort: ThinkingEffort.high,
  contentVersion: contentVersion,
  createdAt: createdAt,
  updatedAt: createdAt,
);

void main() {
  late FakeAiConfigRepository configRepository;
  late FakeAiGateway gateway;
  late FakeExplanationCacheRepository cacheRepository;
  late ExplanationController controller;

  ExplanationController create({bool cachedOnly = false}) {
    controller = ExplanationController(
      query: _query,
      aiConfigRepository: configRepository,
      gateway: gateway,
      contentVersion: '2024-v1',
      cacheRepository: cacheRepository,
      cachedOnly: cachedOnly,
    );
    return controller;
  }

  Future<void> emit(AiStreamEvent event) async {
    gateway.lastStream.add(event);
    await pumpEventQueue();
  }

  Future<void> complete({
    String content = _content,
    String reasoning = _reasoning,
    String modelName = 'deepseek-reasoner',
    Duration duration = const Duration(milliseconds: 3200),
  }) async {
    await emit(
      AiStreamCompleted(
        content: content,
        reasoning: reasoning,
        modelName: modelName,
        reasoningDuration: duration,
      ),
    );
  }

  setUp(() {
    configRepository = FakeAiConfigRepository(active: _active());
    gateway = FakeAiGateway();
    cacheRepository = FakeExplanationCacheRepository();
  });

  tearDown(() async {
    await cacheRepository.dispose();
  });

  group('缓存命中', () {
    test('版本一致的缓存直接展示且不请求，即使没有可用 Key', () async {
      configRepository.active = null;
      await cacheRepository.save(_cached());
      create();

      await controller.start();

      expect(controller.phase, ExplanationPhase.cacheHit);
      expect(controller.statusLabel, '缓存命中');
      expect(controller.modelName, 'cached-model');
      expect(controller.explanation?.contextMeaning, '旧释义。');
      expect(controller.partial?.contextMeaning, '旧释义。');
      expect(controller.reasoningText, _reasoning);
      expect(controller.reasoningDuration, const Duration(milliseconds: 2500));
      expect(controller.hasUsableConfig, isFalse);
      expect(controller.canRegenerate, isFalse);
      expect(gateway.requests, isEmpty);
      expect(controller.isStreaming, isFalse);
    });

    test('有可用方案时缓存命中仍允许重新生成', () async {
      await cacheRepository.save(_cached());
      create();

      await controller.start();

      expect(controller.phase, ExplanationPhase.cacheHit);
      expect(controller.hasUsableConfig, isTrue);
      expect(controller.canRegenerate, isTrue);
      expect(gateway.requests, isEmpty);
    });

    test('重复 start 只读取缓存一次且不请求', () async {
      await cacheRepository.save(_cached());
      create();

      await controller.start();
      await controller.start();

      expect(controller.phase, ExplanationPhase.cacheHit);
      expect(gateway.requests, isEmpty);
    });
  });

  group('缓存版本', () {
    test('内容版本不一致视为未命中且不展示旧释义', () async {
      await cacheRepository.save(_cached(contentVersion: '2023-v9'));
      create();

      await controller.start();

      expect(controller.phase, ExplanationPhase.streaming);
      expect(controller.explanation, isNull);
      expect(controller.statusLabel, '实时生成');
      expect(gateway.requests, hasLength(1));
    });
  });

  group('缓存写入', () {
    test('完整解析成功后写入一次缓存并进入完成态', () async {
      create();
      await controller.start();
      await emit(const AiReasoningDelta(_reasoning));
      await emit(
        const AiContentDelta(
          _content,
          reasoningDuration: Duration(milliseconds: 3200),
        ),
      );
      await complete();

      expect(controller.phase, ExplanationPhase.completed);
      expect(controller.statusLabel, '实时生成');
      expect(controller.isStreaming, isFalse);
      expect(cacheRepository.saveCount, 1);
      final saved = cacheRepository.entries.single;
      expect(saved.passageKey, _query.passageKey);
      expect(saved.sentenceKey, _query.sentenceKey);
      expect(saved.normalizedText, _query.normalizedText);
      expect(saved.contextMeaning, contains('解释'));
      expect(saved.modelName, 'deepseek-reasoner');
      expect(saved.contentVersion, '2024-v1');
      expect(saved.reasoning, _reasoning);
      expect(saved.reasoningMs, controller.reasoningDuration!.inMilliseconds);
      expect(saved.thinkingEffort, ThinkingEffort.low);
    });

    test('重复完成事件不会重复写缓存', () async {
      create();
      await controller.start();
      await complete();
      await complete(content: '不同的内容');

      expect(cacheRepository.saveCount, 1);
      expect(controller.explanation?.contextMeaning, contains('解释'));
    });

    test('流式未完成就关闭立即取消且不写缓存', () async {
      create();
      await controller.start();
      await emit(const AiReasoningDelta('思考中'));

      controller.dispose();
      await pumpEventQueue();

      expect(gateway.cancelled, isTrue);
      expect(cacheRepository.saveCount, 0);
      expect(cacheRepository.entries, isEmpty);
    });
  });

  group('重新生成', () {
    test('成功后覆盖旧缓存并保留 id 与 createdAt，页脚状态与模型更新', () async {
      await cacheRepository.save(_cached());
      create();
      await controller.start();
      expect(controller.phase, ExplanationPhase.cacheHit);

      await controller.regenerate();

      expect(controller.phase, ExplanationPhase.streaming);
      expect(controller.statusLabel, '实时生成');
      expect(controller.explanation, isNull);
      expect(gateway.requests, hasLength(1));

      await complete();
      await pumpEventQueue();

      expect(controller.phase, ExplanationPhase.completed);
      expect(controller.statusLabel, '实时生成');
      expect(controller.modelName, 'deepseek-reasoner');
      expect(cacheRepository.entries, hasLength(1));
      final saved = cacheRepository.entries.single;
      expect(saved.id, 'cache-old');
      expect(saved.createdAt, 111);
      expect(saved.contextMeaning, contains('解释'));
      expect(saved.modelName, 'deepseek-reasoner');
      expect(saved.reasoningMs, controller.reasoningDuration!.inMilliseconds);
      expect(cacheRepository.saveCount, 2);
    });

    test('失败时保留旧缓存并展示错误，不写半成品', () async {
      await cacheRepository.save(_cached());
      create();
      await controller.start();

      gateway.error = const AiException(
        kind: AiErrorKind.rateLimited,
        message: 'Rate limit',
        statusCode: 429,
      );
      await controller.regenerate();
      await pumpEventQueue();

      expect(controller.phase, ExplanationPhase.error);
      expect(controller.errorMessage, '限流或额度不足');
      expect(cacheRepository.entries, hasLength(1));
      expect(cacheRepository.entries.single.contextMeaning, '旧释义。');
      expect(cacheRepository.saveCount, 1);
      expect(controller.explanation?.contextMeaning, '旧释义。');
      expect(controller.canRegenerate, isFalse);
    });

    test('重新生成中关闭取消请求并保留旧缓存', () async {
      await cacheRepository.save(_cached());
      create();
      await controller.start();

      await controller.regenerate();
      await emit(const AiReasoningDelta('新的思考'));
      controller.dispose();
      await pumpEventQueue();

      expect(gateway.cancelled, isTrue);
      expect(cacheRepository.entries, hasLength(1));
      expect(cacheRepository.entries.single.contextMeaning, '旧释义。');
      expect(cacheRepository.saveCount, 1);
    });

    test('cachedOnly 打开不请求，缓存命中后可手动重新生成', () async {
      await cacheRepository.save(_cached());
      create(cachedOnly: true);
      await controller.start();

      expect(controller.phase, ExplanationPhase.cacheHit);
      expect(gateway.requests, isEmpty);
      expect(controller.canRegenerate, isTrue);

      await controller.regenerate();

      expect(controller.phase, ExplanationPhase.streaming);
      expect(gateway.requests, hasLength(1));
    });

    test('重新生成失败后重试直接请求模型，不再读取缓存', () async {
      await cacheRepository.save(_cached());
      create();
      await controller.start();
      expect(controller.phase, ExplanationPhase.cacheHit);

      gateway.error = const AiException(
        kind: AiErrorKind.rateLimited,
        message: 'Rate limit',
        statusCode: 429,
      );
      await controller.regenerate();
      await pumpEventQueue();
      expect(controller.phase, ExplanationPhase.error);
      expect(gateway.requests, hasLength(1));

      gateway.error = null;
      await controller.retry();

      expect(controller.phase, ExplanationPhase.streaming);
      expect(controller.statusLabel, '实时生成');
      expect(controller.statusLabel, isNot('缓存命中'));
      expect(gateway.requests, hasLength(2));
      expect(cacheRepository.entries.single.contextMeaning, '旧释义。');

      await complete();
      expect(controller.phase, ExplanationPhase.completed);
      expect(cacheRepository.entries.single.contextMeaning, contains('解释'));
    });
  });
}
