import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/ai/ai_request.dart';
import 'package:readingbook/ai/ai_protocol.dart';
import 'package:readingbook/data/ai/secret_store.dart';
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

ActiveAiConfig _active({
  String model = 'deepseek-chat',
  ThinkingEffort effort = ThinkingEffort.low,
}) => ActiveAiConfig(
  config: AiConfig(
    id: 'config-1',
    name: 'DeepSeek',
    baseUrl: 'https://api.deepseek.com',
    model: model,
    thinkingEffort: effort,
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

void main() {
  late FakeAiConfigRepository repository;
  late FakeAiGateway gateway;
  late ExplanationController controller;

  ExplanationController create() {
    controller = ExplanationController(
      query: _query,
      aiRequest: AiRequestRunner(
        aiConfigRepository: repository,
        gateway: gateway,
      ),
      contentVersion: '2024-v1',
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
    Duration duration = const Duration(milliseconds: 3200),
    String modelName = 'deepseek-chat',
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
    repository = FakeAiConfigRepository(active: _active());
    gateway = FakeAiGateway();
  });

  group('ExplanationController 实时生成', () {
    test('使用当前方案发起流式请求', () async {
      create();
      await controller.start();

      expect(controller.phase, ExplanationPhase.streaming);
      expect(controller.statusLabel, '实时生成');
      expect(controller.isStreaming, isTrue);
      expect(controller.modelName, 'deepseek-chat');
      expect(controller.hasUsableConfig, isTrue);
      expect(gateway.requests, hasLength(1));
      final request = gateway.requests.single;
      expect(request.baseUrl, 'https://api.deepseek.com');
      expect(request.apiKey, 'sk-secret');
      expect(request.model, 'deepseek-chat');
      expect(request.thinkingEffort, ThinkingEffort.low);
      expect(request.query, 'Accounted for');
      expect(request.sentence, _query.sentenceText);
      expect(request.paragraph, _query.paragraphText);
      expect(request.sentenceTranslation, _query.sentenceTranslation);

      controller.dispose();
    });

    test('推理累积，元数据首行不折叠，正文首段出现后折叠并部分解析', () async {
      create();
      await controller.start();

      await emit(const AiReasoningDelta('先理解'));
      await emit(const AiReasoningDelta('句子。'));

      expect(controller.reasoningText, '先理解句子。');
      expect(controller.hasReasoning, isTrue);
      expect(controller.reasoningExpanded, isTrue);
      expect(controller.partial, isNull);

      await emit(const AiContentDelta('词条原形：account for\n\n'));

      expect(controller.reasoningDuration, isNull);
      expect(controller.reasoningExpanded, isTrue);
      expect(controller.partial?.lemma, 'account for');
      expect(controller.partial?.contextMeaning, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 20));
      await emit(const AiContentDelta('【本句语境释义】\n本句中'));

      expect(controller.reasoningDuration, isNotNull);
      expect(
        controller.reasoningDuration!,
        greaterThanOrEqualTo(const Duration(milliseconds: 10)),
      );
      expect(controller.reasoningExpanded, isFalse);
      expect(controller.partial?.contextMeaning, '本句中');
      expect(controller.isStreaming, isTrue);

      controller.toggleReasoning();
      expect(controller.reasoningExpanded, isTrue);
      controller.toggleReasoning();
      expect(controller.reasoningExpanded, isFalse);

      controller.dispose();
    });

    test('完成后构造 Explanation 并使用当前方案思考强度', () async {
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
      expect(controller.isStreaming, isFalse);
      expect(controller.statusLabel, '实时生成');
      expect(controller.partial?.contextMeaning, contains('解释'));
      final explanation = controller.explanation!;
      expect(explanation.passageKey, _query.passageKey);
      expect(explanation.sentenceKey, _query.sentenceKey);
      expect(explanation.normalizedText, _query.normalizedText);
      expect(explanation.lemma, 'account for');
      expect(explanation.contextMeaning, contains('解释'));
      expect(explanation.morphology, isNull);
      expect(explanation.usage, 'account for the delay');
      expect(explanation.reasoning, _reasoning);
      expect(
        explanation.reasoningMs,
        controller.reasoningDuration!.inMilliseconds,
      );
      expect(
        controller.reasoningDuration,
        lessThan(const Duration(milliseconds: 3200)),
      );
      expect(explanation.modelName, 'deepseek-chat');
      expect(explanation.thinkingEffort, ThinkingEffort.low);
      expect(explanation.contentVersion, '2024-v1');

      controller.dispose();
    });

    test('没有推理流时推理文本为空', () async {
      create();
      await controller.start();
      await emit(
        const AiContentDelta(
          _content,
          reasoningDuration: Duration(milliseconds: 100),
        ),
      );
      await complete(
        reasoning: '',
        duration: const Duration(milliseconds: 100),
      );

      expect(controller.hasReasoning, isFalse);
      expect(controller.reasoningText, isEmpty);
      expect(controller.explanation?.reasoning, isNull);
      expect(controller.explanation?.reasoningMs, isNull);

      controller.dispose();
    });

    test('正文为空完成时进入格式错误且不产生 Explanation', () async {
      create();
      await controller.start();
      await complete(content: '');

      expect(controller.phase, ExplanationPhase.error);
      expect(controller.errorMessage, contains('响应格式异常'));
      expect(controller.explanation, isNull);

      controller.dispose();
    });

    test('start 幂等，只请求一次', () async {
      create();
      await controller.start();
      await controller.start();

      expect(gateway.requests, hasLength(1));

      controller.dispose();
    });

    test('dispose 取消流且不再请求', () async {
      create();
      await controller.start();
      await emit(const AiReasoningDelta('思考'));

      controller.dispose();
      await Future<void>.delayed(Duration.zero);

      expect(gateway.cancelled, isTrue);
      expect(gateway.requests, hasLength(1));
    });
  });

  group('ExplanationController 状态', () {
    test('没有当前方案时进入 unconfigured 且不请求', () async {
      repository.active = null;
      create();
      await controller.start();

      expect(controller.phase, ExplanationPhase.unconfigured);
      expect(controller.isStreaming, isFalse);
      expect(controller.hasUsableConfig, isFalse);
      expect(gateway.requests, isEmpty);

      controller.dispose();
    });

    test('安全存储不可读时进入 unconfigured 并说明原因', () async {
      repository.loadError = const SecretStoreException('无法访问系统安全存储');
      create();
      await controller.start();

      expect(controller.phase, ExplanationPhase.unconfigured);
      expect(controller.errorMessage, contains('安全存储'));

      controller.dispose();
    });

    test('网关错误进入 error 并展示分类文案', () async {
      gateway.error = const AiException(
        kind: AiErrorKind.unauthorized,
        message: 'Invalid key',
        statusCode: 401,
      );
      create();
      await controller.start();
      await pumpEventQueue();

      expect(controller.phase, ExplanationPhase.error);
      expect(controller.errorMessage, 'API Key 无效或无权限');
      expect(controller.isStreaming, isFalse);

      controller.dispose();
    });

    test('retry 重新检查方案并发起新请求', () async {
      gateway.error = const AiException(
        kind: AiErrorKind.rateLimited,
        message: 'Rate limit',
        statusCode: 429,
      );
      create();
      await controller.start();
      await pumpEventQueue();
      expect(controller.phase, ExplanationPhase.error);

      gateway.error = null;
      await controller.retry();

      expect(controller.phase, ExplanationPhase.streaming);
      expect(controller.errorMessage, isNull);
      expect(gateway.requests, hasLength(2));

      await emit(
        const AiContentDelta(
          _content,
          reasoningDuration: Duration(milliseconds: 50),
        ),
      );
      await complete(reasoning: '', duration: const Duration(milliseconds: 50));
      expect(controller.phase, ExplanationPhase.completed);

      controller.dispose();
    });

    test('retry 后仍未配置则回到 unconfigured', () async {
      repository.active = null;
      create();
      await controller.start();
      expect(controller.phase, ExplanationPhase.unconfigured);

      await controller.retry();

      expect(controller.phase, ExplanationPhase.unconfigured);
      expect(gateway.requests, isEmpty);

      controller.dispose();
    });
  });
}
