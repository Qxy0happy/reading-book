import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:readingbook/ai/ai_gateway.dart';
import 'package:readingbook/ai/ai_protocol.dart';
import 'package:readingbook/domain/models.dart';

void main() {
  http.Response okResponse() => http.Response(
    jsonEncode({
      'choices': [
        {
          'message': {'content': 'OK'},
        },
      ],
    }),
    200,
    headers: {'content-type': 'application/json'},
  );

  Future<void> connect(
    AiGateway gateway, {
    String apiKey = 'sk-test',
    ThinkingEffort effort = ThinkingEffort.defaultEffort,
  }) {
    return gateway.testConnection(
      baseUrl: 'https://api.deepseek.com',
      apiKey: apiKey,
      model: 'deepseek-chat',
      thinkingEffort: effort,
    );
  }

  Future<AiException> captureError(Future<void> Function() action) async {
    try {
      await action();
    } on AiException catch (error) {
      return error;
    }
    fail('预期抛出 AiException');
  }

  group('AiGateway.testConnection', () {
    test('成功时使用表单值发起非流式最小请求', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return okResponse();
      });
      final gateway = AiGateway(clientFactory: () => client);

      await connect(gateway, apiKey: 'sk-form', effort: ThinkingEffort.low);

      expect(captured.method, 'POST');
      expect(
        captured.url.toString(),
        'https://api.deepseek.com/chat/completions',
      );
      expect(captured.headers['authorization'], 'Bearer sk-form');
      expect(captured.headers['content-type'], startsWith('application/json'));
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['model'], 'deepseek-chat');
      expect(body['stream'], isFalse);
      expect(body['max_tokens'], 16);
      expect(body['reasoning_effort'], 'low');
      expect(body['messages'], [
        {'role': 'user', 'content': '只回复 OK'},
      ]);
      expect(body.containsKey('temperature'), isFalse);
      expect(body.containsKey('thinking'), isFalse);
    });

    test('默认思考强度请求不含 reasoning_effort', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return okResponse();
      });

      await connect(AiGateway(clientFactory: () => client));

      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body.containsKey('reasoning_effort'), isFalse);
    });

    test('401 与 403 映射为 unauthorized 且脱敏 Key', () async {
      for (final status in [401, 403]) {
        final client = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': {'message': 'Invalid key sk-secret-123'},
            }),
            status,
          ),
        );
        final error = await captureError(
          () => connect(
            AiGateway(clientFactory: () => client),
            apiKey: 'sk-secret-123',
          ),
        );

        expect(error.kind, AiErrorKind.unauthorized);
        expect(error.statusCode, status);
        expect(error.message, contains('***'));
        expect(error.message, isNot(contains('sk-secret-123')));
      }
    });

    test('429 映射为 rateLimited', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'message': 'Rate limit exceeded'},
          }),
          429,
        ),
      );

      final error = await captureError(
        () => connect(AiGateway(clientFactory: () => client)),
      );

      expect(error.kind, AiErrorKind.rateLimited);
    });

    test('5xx 映射为 server', () async {
      for (final status in [500, 503]) {
        final client = MockClient(
          (_) async => http.Response('upstream failure', status),
        );

        final error = await captureError(
          () => connect(AiGateway(clientFactory: () => client)),
        );

        expect(error.kind, AiErrorKind.server);
        expect(error.statusCode, status);
      }
    });

    test('400 拒绝 reasoning_effort 时明确报错且不重试', () async {
      var calls = 0;
      final client = MockClient((_) async {
        calls += 1;
        return http.Response(
          jsonEncode({
            'error': {'message': 'Unsupported parameter: reasoning_effort'},
          }),
          400,
        );
      });
      final error = await captureError(
        () => connect(
          AiGateway(clientFactory: () => client),
          effort: ThinkingEffort.medium,
        ),
      );

      expect(error.kind, AiErrorKind.rejectedReasoning);
      expect(error.userMessage, contains('默认'));
      expect(calls, 1);
    });

    test('其他 4xx 映射为 invalidRequest', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'message': 'Model not found'},
          }),
          404,
        ),
      );

      final error = await captureError(
        () => connect(AiGateway(clientFactory: () => client)),
      );

      expect(error.kind, AiErrorKind.invalidRequest);
      expect(error.message, contains('Model not found'));
    });

    test('请求超时映射为 timeout', () async {
      final pending = Completer<http.Response>();
      final client = MockClient((_) => pending.future);
      final gateway = AiGateway(
        clientFactory: () => client,
        connectTimeout: const Duration(milliseconds: 10),
      );

      final error = await captureError(() => connect(gateway));

      expect(error.kind, AiErrorKind.timeout);
    });

    test('网络异常映射为 network', () async {
      final client = MockClient(
        (_) async => throw const SocketException('network is down'),
      );

      final error = await captureError(
        () => connect(AiGateway(clientFactory: () => client)),
      );

      expect(error.kind, AiErrorKind.network);
    });

    test('底层 ClientException 也映射为 network', () async {
      final client = MockClient(
        (_) async => throw http.ClientException('connection closed'),
      );

      final error = await captureError(
        () => connect(AiGateway(clientFactory: () => client)),
      );

      expect(error.kind, AiErrorKind.network);
    });

    test('非 JSON 的 2xx 响应映射为 format', () async {
      final client = MockClient((_) async => http.Response('not json', 200));

      final error = await captureError(
        () => connect(AiGateway(clientFactory: () => client)),
      );

      expect(error.kind, AiErrorKind.format);
    });

    test('缺少 choices[0].message.content 映射为 format', () async {
      for (final body in [
        jsonEncode({'choices': []}),
        jsonEncode({
          'choices': [
            {
              'message': {'content': null},
            },
          ],
        }),
      ]) {
        final client = MockClient((_) async => http.Response(body, 200));

        final error = await captureError(
          () => connect(AiGateway(clientFactory: () => client)),
        );

        expect(error.kind, AiErrorKind.format);
      }
    });

    test('每次请求新建并关闭 client', () async {
      final clients = <_ClosingMockClient>[];
      final gateway = AiGateway(
        clientFactory: () {
          final client = _ClosingMockClient(
            MockClient((_) async => okResponse()),
          );
          clients.add(client);
          return client;
        },
      );

      await connect(gateway);
      await connect(gateway);

      expect(clients, hasLength(2));
      expect(clients.every((client) => client.closed), isTrue);
    });
  });

  group('AiGateway.streamExplanation', () {
    const sse = [
      'data: {"model":"m1","choices":[{"delta":{"reasoning_content":"思考"}}]}\n\n',
      'data: {"choices":[{"delta":{"content":"词条原形：account"}}]}\n\n',
      'data: {"choices":[{"delta":{"content":" for\\n【本句语境释义】\\n解释"}}]}\n\n',
      'data: [DONE]\n\n',
    ];

    Stream<AiStreamEvent> stream(
      AiGateway gateway, {
      String model = 'default-model',
    }) => gateway.streamExplanation(
      baseUrl: 'https://api.deepseek.com',
      apiKey: 'sk-test',
      model: model,
      thinkingEffort: ThinkingEffort.low,
      query: 'account for',
      sentence: 'It accounts for the delay.',
      paragraph: 'It accounts for the delay. It is clear.',
      sentenceTranslation: '这解释了延误。',
    );

    test('发送流式请求并按推理、正文、完成顺序产生事件', () async {
      late http.BaseRequest captured;
      late String capturedBody;
      final client = MockClient.streaming((request, bodyStream) async {
        captured = request;
        capturedBody = await bodyStream.bytesToString();
        return http.StreamedResponse(
          Stream.fromIterable(sse.map(utf8.encode)),
          200,
          headers: {'content-type': 'text/event-stream'},
        );
      });
      final gateway = AiGateway(clientFactory: () => client);

      final events = await stream(gateway).toList();

      expect(captured.method, 'POST');
      expect(
        captured.url.toString(),
        'https://api.deepseek.com/chat/completions',
      );
      expect(captured.headers['authorization'], 'Bearer sk-test');
      expect(captured.headers['accept'], 'text/event-stream');
      final body = jsonDecode(capturedBody) as Map<String, dynamic>;
      expect(body['stream'], isTrue);
      expect(body['model'], 'default-model');
      expect(body['reasoning_effort'], 'low');
      final messages = body['messages'] as List;
      expect((messages.first as Map)['role'], 'system');
      expect((messages.last as Map)['content'], contains('查询词：account for'));

      final reasoning = events.whereType<AiReasoningDelta>().toList();
      expect(reasoning.map((event) => event.text).join(), '思考');

      final content = events.whereType<AiContentDelta>().toList();
      expect(content.map((event) => event.text).join(), contains('解释'));
      expect(content.first.reasoningDuration, isNotNull);
      expect(
        content.skip(1).every((event) => event.reasoningDuration == null),
        isTrue,
      );

      final completed = events.whereType<AiStreamCompleted>().single;
      expect(completed.content, contains('【本句语境释义】'));
      expect(completed.reasoning, '思考');
      expect(completed.modelName, 'm1');
      expect(completed.reasoningDuration, isNotNull);
    });

    test('跨 chunk 截断的 SSE 行也能正确拼接', () async {
      final payload = sse.join();
      final chunks = <List<int>>[];
      for (var start = 0; start < payload.length; start += 7) {
        final end = start + 7 > payload.length ? payload.length : start + 7;
        chunks.add(utf8.encode(payload.substring(start, end)));
      }
      final client = MockClient.streaming(
        (_, _) async => http.StreamedResponse(
          Stream.fromIterable(chunks),
          200,
          headers: {'content-type': 'text/event-stream'},
        ),
      );

      final events = await stream(AiGateway(clientFactory: () => client))
          .toList();

      expect(events.whereType<AiStreamCompleted>(), hasLength(1));
      expect(
        events.whereType<AiContentDelta>().map((event) => event.text).join(),
        contains('解释'),
      );
    });

    test('端点忽略 stream 返回普通 JSON 时兼容解析', () async {
      final client = MockClient.streaming(
        (_, _) async => http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode({
                'model': 'm-json',
                'choices': [
                  {
                    'message': {
                      'content': '词条原形：word\n【本句语境释义】\n释义',
                      'reasoning_content': '先思考',
                    },
                  },
                ],
              }),
            ),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );

      final events = await stream(
        AiGateway(clientFactory: () => client),
        model: 'configured',
      ).toList();

      expect(events.whereType<AiReasoningDelta>().single.text, '先思考');
      final content = events.whereType<AiContentDelta>().single;
      expect(content.text, contains('释义'));
      expect(content.reasoningDuration, isNotNull);
      final completed = events.whereType<AiStreamCompleted>().single;
      expect(completed.modelName, 'm-json');
      expect(completed.content, contains('释义'));
    });

    test('非 2xx 映射为 AiException 且只发一次错误', () async {
      final client = MockClient.streaming(
        (_, _) async => http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode({
                'error': {'message': 'Invalid key sk-test'},
              }),
            ),
          ),
          401,
          headers: {'content-type': 'application/json'},
        ),
      );

      await expectLater(
        stream(AiGateway(clientFactory: () => client)),
        emitsError(
          isA<AiException>()
              .having((error) => error.kind, 'kind', AiErrorKind.unauthorized)
              .having((error) => error.message, 'message', contains('***')),
        ),
      );
    });

    test('SSE 格式错误映射为 format', () async {
      final client = MockClient.streaming(
        (_, _) async => http.StreamedResponse(
          Stream.value(utf8.encode('data: {broken\n\n')),
          200,
          headers: {'content-type': 'text/event-stream'},
        ),
      );

      await expectLater(
        stream(AiGateway(clientFactory: () => client)),
        emitsError(
          isA<AiException>().having(
            (error) => error.kind,
            'kind',
            AiErrorKind.format,
          ),
        ),
      );
    });

    test('SSE 流在 [DONE] 前结束按格式错误处理', () async {
      final client = MockClient.streaming(
        (_, _) async => http.StreamedResponse(
          Stream.value(
            utf8.encode(
              'data: {"choices":[{"delta":{"content":"词条原形：word"}}]}\n\n',
            ),
          ),
          200,
          headers: {'content-type': 'text/event-stream'},
        ),
      );

      await expectLater(
        stream(AiGateway(clientFactory: () => client)),
        emitsInOrder([
          isA<AiContentDelta>(),
          emitsError(
            isA<AiException>().having(
              (error) => error.kind,
              'kind',
              AiErrorKind.format,
            ),
          ),
        ]),
      );
    });

    test('连接超时映射为 timeout', () async {
      final pending = Completer<http.StreamedResponse>();
      final client = MockClient.streaming((_, _) => pending.future);
      final gateway = AiGateway(
        clientFactory: () => client,
        connectTimeout: const Duration(milliseconds: 20),
      );

      await expectLater(
        stream(gateway),
        emitsError(
          isA<AiException>().having(
            (error) => error.kind,
            'kind',
            AiErrorKind.timeout,
          ),
        ),
      );
    });

    test('流空闲超时映射为 timeout', () async {
      final body = StreamController<List<int>>();
      addTearDown(body.close);
      final client = MockClient.streaming(
        (_, _) async => http.StreamedResponse(
          body.stream,
          200,
          headers: {'content-type': 'text/event-stream'},
        ),
      );
      body.add(
        utf8.encode('data: {"choices":[{"delta":{"content":"a"}}]}\n\n'),
      );
      final gateway = AiGateway(
        clientFactory: () => client,
        connectTimeout: const Duration(seconds: 2),
        idleTimeout: const Duration(milliseconds: 30),
        totalTimeout: const Duration(seconds: 2),
      );

      await expectLater(
        stream(gateway),
        emitsInOrder([
          isA<AiContentDelta>(),
          emitsError(
            isA<AiException>().having(
              (error) => error.kind,
              'kind',
              AiErrorKind.timeout,
            ),
          ),
        ]),
      );
    });

    test('取消订阅时立即关闭 client', () async {
      final body = StreamController<List<int>>();
      addTearDown(body.close);
      final client = _ClosingMockClient(
        MockClient.streaming(
          (_, _) async => http.StreamedResponse(
            body.stream,
            200,
            headers: {'content-type': 'text/event-stream'},
          ),
        ),
      );
      final gateway = AiGateway(clientFactory: () => client);
      body.add(
        utf8.encode(
          'data: {"choices":[{"delta":{"reasoning_content":"思考"}}]}\n\n',
        ),
      );

      final first = await stream(gateway).first;
      expect(first, isA<AiReasoningDelta>());
      await Future<void>.delayed(Duration.zero);

      expect(client.closed, isTrue);
    });
  });
}

class _ClosingMockClient extends http.BaseClient {
  _ClosingMockClient(this._inner);

  final http.Client _inner;
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      _inner.send(request);

  @override
  void close() {
    closed = true;
    _inner.close();
  }
}
