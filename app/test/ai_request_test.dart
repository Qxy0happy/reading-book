import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/ai/ai_gateway.dart';
import 'package:readingbook/ai/ai_protocol.dart';
import 'package:readingbook/ai/ai_request.dart';
import 'package:readingbook/data/ai/secret_store.dart';
import 'package:readingbook/domain/models.dart';

import 'fakes.dart';
import 'question_fixtures.dart';

class _ThrowingGateway extends AiGateway {
  @override
  Stream<AiStreamEvent> streamExplanation({
    required String baseUrl,
    required String apiKey,
    required String model,
    required ThinkingEffort thinkingEffort,
    required String query,
    required String sentence,
    required String paragraph,
    required String? sentenceTranslation,
  }) {
    throw StateError('boom');
  }
}

void main() {
  group('resolveConfig', () {
    test('有当前方案时返回 AiConfigReady', () async {
      final runner = AiRequestRunner(
        aiConfigRepository: FakeAiConfigRepository(
          active: testActiveAiConfig(),
        ),
        gateway: FakeAiGateway(),
      );

      final resolution = await runner.resolveConfig();

      expect(resolution, isA<AiConfigReady>());
      expect((resolution as AiConfigReady).active.apiKey, 'sk-test');
      expect(resolution.failureMessage, isNull);
      expect(resolution.configError, isNull);
    });

    test('没有当前方案时返回 AiConfigMissing', () async {
      final runner = AiRequestRunner(
        aiConfigRepository: FakeAiConfigRepository(active: null),
        gateway: FakeAiGateway(),
      );

      final resolution = await runner.resolveConfig();

      expect(resolution, isA<AiConfigMissing>());
      expect(resolution.failureMessage, isNull);
      expect(resolution.configError, isNull);
    });

    test('安全存储异常返回 AiConfigSecureStorageUnavailable', () async {
      final runner = AiRequestRunner(
        aiConfigRepository: FakeAiConfigRepository(
          loadError: const SecretStoreException('无法访问系统安全存储'),
        ),
        gateway: FakeAiGateway(),
      );

      final resolution = await runner.resolveConfig();

      expect(resolution, isA<AiConfigSecureStorageUnavailable>());
      expect(resolution.configError, '无法访问系统安全存储');
      expect(resolution.failureMessage, contains('安全存储'));
    });

    test('读取方案失败返回 AiConfigLoadFailed', () async {
      final error = Exception('db locked');
      final runner = AiRequestRunner(
        aiConfigRepository: FakeAiConfigRepository(loadError: error),
        gateway: FakeAiGateway(),
      );

      final resolution = await runner.resolveConfig();

      expect(resolution, isA<AiConfigLoadFailed>());
      expect(resolution.configError, '$error');
      expect(resolution.failureMessage, '无法读取 API 方案：$error');
    });
  });

  group('start', () {
    test('解释请求转发参数，并回调事件与 stream done', () async {
      final gateway = FakeAiGateway();
      final runner = AiRequestRunner(
        aiConfigRepository: FakeAiConfigRepository(),
        gateway: gateway,
      );
      final events = <AiStreamEvent>[];
      var done = 0;

      final handle = runner.start(
        active: testActiveAiConfig(),
        request: const AiExplanationRequest(
          query: 'Accounted for',
          sentence: 'Accounted for the delay.',
          paragraph: 'Accounted for the delay.',
          sentenceTranslation: '考虑到延误。',
        ),
        listener: AiRequestListener(
          onEvent: events.add,
          onError: (message) => fail('不应报错：$message'),
          onDone: () => done++,
        ),
      );

      final request = gateway.requests.single;
      expect(request.baseUrl, 'https://api.example.com');
      expect(request.apiKey, 'sk-test');
      expect(request.model, 'fake-model');
      expect(request.thinkingEffort, ThinkingEffort.defaultEffort);
      expect(request.query, 'Accounted for');
      expect(request.sentence, 'Accounted for the delay.');
      expect(request.paragraph, 'Accounted for the delay.');
      expect(request.sentenceTranslation, '考虑到延误。');

      gateway.lastStream
        ..add(const AiReasoningDelta('先想'))
        ..add(const AiContentDelta('词条原形：account for'))
        ..add(
          const AiStreamCompleted(
            content: '词条原形：account for',
            reasoning: '先想',
            modelName: 'fake-model',
            reasoningDuration: Duration(milliseconds: 10),
          ),
        );
      await pumpEventQueue();
      expect(events, hasLength(3));
      expect(done, 0);

      await gateway.lastStream.close();
      await pumpEventQueue();
      expect(done, 1);
      await handle.cancel();
    });

    test('对话请求转发消息与 maxTokens', () async {
      final gateway = FakeAiGateway();
      final runner = AiRequestRunner(
        aiConfigRepository: FakeAiConfigRepository(),
        gateway: gateway,
      );
      final events = <AiStreamEvent>[];
      var done = 0;

      final handle = runner.start(
        active: testActiveAiConfig(),
        request: AiChatRequest(
          messages: const [
            {'role': 'system', 'content': '原文'},
            {'role': 'user', 'content': '为什么选 C？'},
          ],
          maxTokens: 128,
        ),
        listener: AiRequestListener(
          onEvent: events.add,
          onError: (message) => fail('不应报错：$message'),
          onDone: () => done++,
        ),
      );

      expect(gateway.chatRequests, hasLength(1));
      expect(gateway.chatRequests.single.last['content'], '为什么选 C？');
      expect(gateway.chatMaxTokens.single, 128);

      gateway.lastStream.add(
        const AiStreamCompleted(
          content: '回答',
          reasoning: '',
          modelName: 'fake-model',
          reasoningDuration: Duration.zero,
        ),
      );
      await pumpEventQueue();
      expect(events, hasLength(1));
      await gateway.lastStream.close();
      await pumpEventQueue();
      expect(done, 1);
      await handle.cancel();
    });

    test('流错误映射 AiException 分类文案', () async {
      final gateway = FakeAiGateway()
        ..error = const AiException(
          kind: AiErrorKind.rateLimited,
          message: 'Rate limit',
          statusCode: 429,
        );
      final runner = AiRequestRunner(
        aiConfigRepository: FakeAiConfigRepository(),
        gateway: gateway,
      );
      final errors = <String>[];

      final handle = runner.start(
        active: testActiveAiConfig(),
        request: const AiExplanationRequest(
          query: 'q',
          sentence: 's',
          paragraph: 'p',
          sentenceTranslation: null,
        ),
        listener: AiRequestListener(
          onEvent: (_) {},
          onError: errors.add,
          onDone: () {},
        ),
      );
      await pumpEventQueue();

      expect(errors, ['限流或额度不足']);
      await handle.cancel();
    });

    test('同步异常映射为请求失败文案', () async {
      final runner = AiRequestRunner(
        aiConfigRepository: FakeAiConfigRepository(),
        gateway: _ThrowingGateway(),
      );
      final errors = <String>[];

      final handle = runner.start(
        active: testActiveAiConfig(),
        request: const AiExplanationRequest(
          query: 'q',
          sentence: 's',
          paragraph: 'p',
          sentenceTranslation: null,
        ),
        listener: AiRequestListener(
          onEvent: (_) {},
          onError: errors.add,
          onDone: () {},
        ),
      );

      expect(errors, ['请求失败：Bad state: boom']);
      await handle.cancel();
    });

    test('cancel 取消底层订阅且幂等', () async {
      final gateway = FakeAiGateway();
      final runner = AiRequestRunner(
        aiConfigRepository: FakeAiConfigRepository(),
        gateway: gateway,
      );

      final handle = runner.start(
        active: testActiveAiConfig(),
        request: const AiExplanationRequest(
          query: 'q',
          sentence: 's',
          paragraph: 'p',
          sentenceTranslation: null,
        ),
        listener: AiRequestListener(
          onEvent: (_) {},
          onError: (_) {},
          onDone: () {},
        ),
      );

      await handle.cancel();
      await handle.cancel();
      expect(gateway.cancelled, isTrue);
    });
  });
}
