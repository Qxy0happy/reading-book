import 'dart:convert';

import '../domain/models.dart';

const _maxServerMessageLength = 300;

/// API 根地址后拼接 `chat/completions`；不自动补 `/v1`。
Uri chatCompletionsUri(String baseUrl) {
  final uri = Uri.parse(baseUrl.trim());
  final path = uri.path.replaceAll(RegExp(r'/+$'), '');
  return uri.replace(
    path: '$path/chat/completions',
    query: null,
    fragment: null,
  );
}

/// 构造 chat completion 请求体。
///
/// 思考强度为默认时完全不发送 `reasoning_effort`；不发送
/// `temperature`、`thinking` 等额外字段。
Map<String, Object?> buildChatCompletionBody({
  required String model,
  required List<Map<String, String>> messages,
  required bool stream,
  ThinkingEffort thinkingEffort = ThinkingEffort.defaultEffort,
  int? maxTokens,
}) {
  final body = <String, Object?>{
    'model': model,
    'stream': stream,
    'messages': messages,
  };
  final reasoningEffort = thinkingEffort.reasoningEffort;
  if (reasoningEffort != null) {
    body['reasoning_effort'] = reasoningEffort;
  }
  if (maxTokens != null) {
    body['max_tokens'] = maxTokens;
  }
  return body;
}

String buildTestConnectionPrompt() => '只回复 OK';

/// 提取服务端错误消息：优先 `error.message`，其次顶层 `message`，
/// 最后使用响应原文；结果截断到 300 字符。
String extractServerErrorMessage(String body) =>
    _truncate(_serverMessage(body));

String _truncate(String value) {
  if (value.length <= _maxServerMessageLength) return value;
  return '${value.substring(0, _maxServerMessageLength - 1)}…';
}

enum AiErrorKind {
  unauthorized,
  rateLimited,
  server,
  timeout,
  network,
  format,
  rejectedReasoning,
  invalidRequest,
  unknown,
}

class AiException implements Exception {
  const AiException({
    required this.kind,
    required this.message,
    this.statusCode,
    this.cause,
  });

  final AiErrorKind kind;
  final String message;
  final int? statusCode;
  final Object? cause;

  String get userMessage => switch (kind) {
    AiErrorKind.unauthorized => 'API Key 无效或无权限',
    AiErrorKind.rateLimited => '限流或额度不足',
    AiErrorKind.server =>
      statusCode == null ? '服务端错误' : '服务端错误（状态码 $statusCode）',
    AiErrorKind.timeout => '请求超时',
    AiErrorKind.network => '无法连接网络',
    AiErrorKind.format => '响应格式异常',
    AiErrorKind.rejectedReasoning => '端点不支持 reasoning_effort：请将思考强度改为「默认」或更换端点',
    AiErrorKind.invalidRequest => message.isEmpty ? '请求无效' : '请求无效：$message',
    AiErrorKind.unknown => message.isEmpty ? '请求失败' : '请求失败：$message',
  };

  @override
  String toString() => 'AiException(${kind.name}): $userMessage';
}

/// 将非 2xx 响应映射为带中文提示的 [AiException]。
///
/// 服务端消息会先脱敏 API Key，再截断到 300 字符；是否拒绝
/// `reasoning_effort` 用原始响应判断，避免超长消息截断后漏判。
AiException mapHttpError(int status, String body, {required String apiKey}) {
  final rawMessage = _serverMessage(body);
  final lower = rawMessage.toLowerCase();
  final message = _truncate(_redact(rawMessage, apiKey));

  final AiErrorKind kind;
  if (status == 401 || status == 403) {
    kind = AiErrorKind.unauthorized;
  } else if (status == 429) {
    kind = AiErrorKind.rateLimited;
  } else if (status >= 500 && status <= 599) {
    kind = AiErrorKind.server;
  } else if (status == 400 &&
      (lower.contains('reasoning_effort') ||
          lower.contains('reasoning effort'))) {
    kind = AiErrorKind.rejectedReasoning;
  } else if (status >= 400 && status <= 499) {
    kind = AiErrorKind.invalidRequest;
  } else {
    kind = AiErrorKind.unknown;
  }

  return AiException(kind: kind, message: message, statusCode: status);
}

/// 与 [extractServerErrorMessage] 相同，但不截断，便于先判断内容。
String _serverMessage(String body) {
  final trimmed = body.trim();
  if (trimmed.isEmpty) return '';

  try {
    final decoded = jsonDecode(trimmed);
    if (decoded is Map) {
      final error = decoded['error'];
      if (error is Map) {
        final message = error['message'];
        if (message is String && message.trim().isNotEmpty) {
          return message.trim();
        }
      } else if (error is String && error.trim().isNotEmpty) {
        return error.trim();
      }
      final message = decoded['message'];
      if (message is String && message.trim().isNotEmpty) {
        return message.trim();
      }
    }
  } on FormatException {
    // 非 JSON 响应直接使用原文。
  }
  return trimmed;
}

String _redact(String value, String apiKey) {
  final key = apiKey.trim();
  if (key.isEmpty) return value;
  return value.replaceAll(key, '***');
}
