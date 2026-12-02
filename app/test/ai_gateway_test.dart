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
