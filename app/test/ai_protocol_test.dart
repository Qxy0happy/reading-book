import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/ai/ai_protocol.dart';
import 'package:readingbook/domain/models.dart';

void main() {
  group('chatCompletionsUri', () {
    test('去尾部斜杠后拼接 chat/completions', () {
      expect(
        chatCompletionsUri('https://api.deepseek.com').toString(),
        'https://api.deepseek.com/chat/completions',
      );
      expect(
        chatCompletionsUri('https://api.deepseek.com/').toString(),
        'https://api.deepseek.com/chat/completions',
      );
    });

    test('不自动补 /v1，保留 Base URL 既有路径', () {
      expect(
        chatCompletionsUri('https://api.openai.com/v1').toString(),
        'https://api.openai.com/v1/chat/completions',
      );
      expect(
        chatCompletionsUri('https://example.com/proxy/').toString(),
        'https://example.com/proxy/chat/completions',
      );
    });
  });

  group('buildChatCompletionBody', () {
    const messages = [
      {'role': 'user', 'content': '只回复 OK'},
    ];

    test('默认不发送 reasoning_effort，也不发送额外参数', () {
      final body = buildChatCompletionBody(
        model: 'deepseek-chat',
        messages: messages,
        stream: false,
        maxTokens: 16,
      );

      expect(body, {
        'model': 'deepseek-chat',
        'stream': false,
        'messages': messages,
        'max_tokens': 16,
      });
      expect(body.containsKey('reasoning_effort'), isFalse);
      expect(body.containsKey('temperature'), isFalse);
      expect(body.containsKey('thinking'), isFalse);
    });

    test('低/中/高分别发送 low/medium/high', () {
      for (final (effort, wire) in [
        (ThinkingEffort.low, 'low'),
        (ThinkingEffort.medium, 'medium'),
        (ThinkingEffort.high, 'high'),
      ]) {
        final body = buildChatCompletionBody(
          model: 'm',
          messages: messages,
          stream: true,
          thinkingEffort: effort,
        );
        expect(body['reasoning_effort'], wire);
      }
    });

    test('maxTokens 为空时不发送 max_tokens', () {
      final body = buildChatCompletionBody(
        model: 'm',
        messages: messages,
        stream: false,
      );

      expect(body.containsKey('max_tokens'), isFalse);
    });
  });

  test('buildTestConnectionPrompt 只要求回复 OK', () {
    expect(buildTestConnectionPrompt(), '只回复 OK');
  });

  group('extractServerErrorMessage', () {
    test('优先取 error.message', () {
      final body = jsonEncode({
        'error': {'message': 'Invalid API key'},
      });

      expect(extractServerErrorMessage(body), 'Invalid API key');
    });

    test('没有 error.message 时取顶层 message', () {
      final body = jsonEncode({'message': 'Model not found'});

      expect(extractServerErrorMessage(body), 'Model not found');
    });

    test('非 JSON 响应使用原文', () {
      expect(extractServerErrorMessage('Bad Gateway'), 'Bad Gateway');
    });

    test('超长消息截断到 300 字符', () {
      final message = extractServerErrorMessage('x' * 400);

      expect(message.length, 300);
      expect(message, endsWith('…'));
    });
  });

  group('mapHttpError', () {
    AiException errorFor(
      int status, {
      String body = 'error',
      String key = 'sk-test',
    }) => mapHttpError(status, body, apiKey: key);

    test('401 与 403 映射为 invalid credentials', () {
      for (final status in [401, 403]) {
        final error = errorFor(status);

        expect(error.kind, AiErrorKind.unauthorized);
        expect(error.statusCode, status);
        expect(error.userMessage, contains('API Key'));
      }
    });

    test('429 映射为 rateLimited', () {
      final error = errorFor(429);

      expect(error.kind, AiErrorKind.rateLimited);
      expect(error.userMessage, contains('限流'));
    });

    test('5xx 映射为 server 且带状态码', () {
      final error = errorFor(503);

      expect(error.kind, AiErrorKind.server);
      expect(error.userMessage, contains('503'));
    });

    test('400 且消息提及 reasoning_effort 映射为 rejectedReasoning', () {
      final body = jsonEncode({
        'error': {'message': 'Unsupported parameter: reasoning_effort'},
      });

      final error = errorFor(400, body: body);

      expect(error.kind, AiErrorKind.rejectedReasoning);
      expect(error.userMessage, contains('默认'));
      expect(error.userMessage, contains('reasoning_effort'));
    });

    test('reasoning_effort 出现在超长消息末尾仍能识别', () {
      final body = jsonEncode({
        'error': {'message': '${'x' * 400} reasoning_effort is not supported'},
      });

      expect(errorFor(400, body: body).kind, AiErrorKind.rejectedReasoning);
    });

    test('其他 4xx 映射为 invalidRequest', () {
      final error = errorFor(404);

      expect(error.kind, AiErrorKind.invalidRequest);
    });

    test('错误消息中的 API Key 被替换且消失', () {
      final body = jsonEncode({
        'error': {'message': 'Invalid key sk-secret-123'},
      });

      final error = errorFor(401, body: body, key: 'sk-secret-123');

      expect(error.message, contains('***'));
      expect(error.message, isNot(contains('sk-secret-123')));
      expect(error.userMessage, isNot(contains('sk-secret-123')));
    });

    test('脱敏后的错误消息仍截断到 300 字符', () {
      final body = jsonEncode({
        'error': {'message': '${'x' * 400} sk-secret-123'},
      });

      final error = errorFor(500, body: body, key: 'sk-secret-123');

      expect(error.message.length, 300);
      expect(error.message, isNot(contains('sk-secret-123')));
    });
  });

  group('explanation prompts', () {
    test('系统提示词约束中文、本句语境且不输出 IPA', () {
      final prompt = buildExplanationSystemPrompt();

      expect(prompt, contains('中文'));
      expect(prompt, contains('本句'));
      expect(prompt, contains('不输出 IPA'));
      expect(prompt, contains('词条原形：'));
      expect(prompt, contains('【本句语境释义】'));
      expect(prompt, contains('【构词方法】'));
      expect(prompt, contains('【常用用法】'));
    });

    test('用户提示词包含查询词、句子、段落与句译文', () {
      final prompt = buildExplanationUserPrompt(
        query: 'account for',
        sentence: 'This accounts for the change.',
        paragraph: 'This accounts for the change. It is clear.',
        sentenceTranslation: '这解释了变化。',
      );

      expect(prompt, contains('查询词：account for'));
      expect(prompt, contains('所在句：This accounts for the change.'));
      expect(
        prompt,
        contains('所在段落：This accounts for the change. It is clear.'),
      );
      expect(prompt, contains('句译文：这解释了变化。'));
    });

    test('没有句译文时明确标注无', () {
      final prompt = buildExplanationUserPrompt(
        query: 'word',
        sentence: 'sentence',
        paragraph: 'paragraph',
        sentenceTranslation: null,
      );

      expect(prompt, contains('句译文：（无）'));
    });
  });

  group('parseSseDataLine', () {
    test('忽略空行、注释与非 data 行', () {
      expect(parseSseDataLine(''), isNull);
      expect(parseSseDataLine('   '), isNull);
      expect(parseSseDataLine(': ping'), isNull);
      expect(parseSseDataLine('event: message'), isNull);
    });

    test('解析正文、推理与模型名', () {
      final delta = parseSseDataLine(
        'data: {"model":"m1","choices":[{"delta":{"content":"Hello",'
        '"reasoning_content":"think"}}]}',
      );

      expect(delta, isNotNull);
      expect(delta!.content, 'Hello');
      expect(delta.reasoning, 'think');
      expect(delta.model, 'm1');
      expect(delta.done, isFalse);
    });

    test('reasoning_content 缺失时使用 reasoning', () {
      final delta = parseSseDataLine(
        'data: {"choices":[{"delta":{"reasoning":"思考"}}]}',
      );

      expect(delta!.reasoning, '思考');
    });

    test('[DONE] 结束', () {
      expect(parseSseDataLine('data: [DONE]')!.done, isTrue);
    });

    test('非法 JSON 抛出 FormatException', () {
      expect(() => parseSseDataLine('data: {broken'), throwsFormatException);
    });
  });

  group('parseJsonCompletion', () {
    test('解析非流式 message 的正文、推理与模型名', () {
      final delta = parseJsonCompletion(
        jsonEncode({
          'model': 'm2',
          'choices': [
            {
              'message': {'content': '正文', 'reasoning_content': '推理'},
            },
          ],
        }),
      );

      expect(delta.content, '正文');
      expect(delta.reasoning, '推理');
      expect(delta.model, 'm2');
      expect(delta.done, isTrue);
    });

    test('缺少 message.content 时抛出 FormatException', () {
      expect(
        () => parseJsonCompletion(
          jsonEncode({
            'choices': [
              {'message': <String, Object?>{}},
            ],
          }),
        ),
        throwsFormatException,
      );
      expect(() => parseJsonCompletion('not json'), throwsFormatException);
    });
  });
}
