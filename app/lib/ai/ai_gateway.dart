import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../domain/models.dart';
import 'ai_protocol.dart';

class AiGateway {
  AiGateway({
    http.Client Function()? clientFactory,
    this.connectTimeout = const Duration(seconds: 60),
    this.idleTimeout = const Duration(seconds: 45),
    this.totalTimeout = const Duration(seconds: 180),
  }) : _clientFactory = clientFactory ?? (() => http.Client());

  final http.Client Function() _clientFactory;

  /// 连接与首字节超时；`testConnection` 将其应用于整个小型非流式请求。
  final Duration connectTimeout;

  /// 流式响应的空闲超时，供 #5 使用。
  final Duration idleTimeout;

  /// 流式请求的总时长上限，供 #5 使用。
  final Duration totalTimeout;

  /// 用当前表单值发起一条最小非流式 chat completion。
  ///
  /// 2xx 且响应包含 `choices[0].message.content` 字符串即视为成功；
  /// 其余情况抛出 [AiException]。每次请求新建并关闭 client。
  Future<void> testConnection({
    required String baseUrl,
    required String apiKey,
    required String model,
    required ThinkingEffort thinkingEffort,
  }) async {
    final client = _clientFactory();
    try {
      final response = await client
          .post(
            chatCompletionsUri(baseUrl),
            headers: {
              'Authorization': 'Bearer $apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(
              buildChatCompletionBody(
                model: model,
                messages: [
                  {'role': 'user', 'content': buildTestConnectionPrompt()},
                ],
                stream: false,
                thinkingEffort: thinkingEffort,
                maxTokens: 16,
              ),
            ),
          )
          .timeout(connectTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw mapHttpError(
          response.statusCode,
          utf8.decode(response.bodyBytes, allowMalformed: true),
          apiKey: apiKey,
        );
      }

      _validateSuccessBody(response);
    } on AiException {
      rethrow;
    } on TimeoutException catch (error) {
      throw AiException(
        kind: AiErrorKind.timeout,
        message: '请求超时',
        cause: error,
      );
    } on SocketException catch (error) {
      throw AiException(
        kind: AiErrorKind.network,
        message: '无法连接网络',
        cause: error,
      );
    } on http.ClientException catch (error) {
      throw AiException(
        kind: AiErrorKind.network,
        message: error.message,
        cause: error,
      );
    } on FormatException catch (error) {
      throw AiException(
        kind: AiErrorKind.format,
        message: '响应格式异常',
        cause: error,
      );
    } catch (error) {
      throw AiException(
        kind: AiErrorKind.unknown,
        message: '请求失败：$error',
        cause: error,
      );
    } finally {
      client.close();
    }
  }

  void _validateSuccessBody(http.Response response) {
    final decoded = jsonDecode(
      utf8.decode(response.bodyBytes, allowMalformed: true),
    );
    if (decoded is! Map) {
      throw const AiException(kind: AiErrorKind.format, message: '响应格式异常');
    }

    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const AiException(kind: AiErrorKind.format, message: '响应格式异常');
    }
    final first = choices.first;
    if (first is! Map) {
      throw const AiException(kind: AiErrorKind.format, message: '响应格式异常');
    }
    final message = first['message'];
    if (message is! Map || message['content'] is! String) {
      throw const AiException(kind: AiErrorKind.format, message: '响应格式异常');
    }
  }
}
