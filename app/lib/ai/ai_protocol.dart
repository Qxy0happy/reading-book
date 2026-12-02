import 'dart:convert';

import 'package:flutter/foundation.dart';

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

String buildExplanationSystemPrompt() =>
    '你是考研英语阅读理解的语境词汇释义助手。请遵守以下要求：\n'
    '1. 全部使用中文回答。\n'
    '2. 必须结合所给句子与句译文，只解释查询词在本句语境中的含义。\n'
    '3. 不编造词根、词缀或词源；没有可靠依据时整节省略【构词方法】。\n'
    '4. 不输出 IPA、音标、朗读建议、题目答案或额外客套话。\n'
    '5. 严格按以下格式输出，首行为「词条原形：<词条原形>」：\n'
    '词条原形：<词条原形>\n\n'
    '【本句语境释义】\n<结合本句的释义>\n\n'
    '【构词方法】\n<仅在可靠时输出>\n\n'
    '【常用用法】\n<高频义项与 1–2 个常见搭配或短例句>';

String buildExplanationUserPrompt({
  required String query,
  required String sentence,
  required String paragraph,
  required String? sentenceTranslation,
}) {
  final translation = sentenceTranslation?.trim();
  return '查询词：$query\n'
      '所在句：$sentence\n'
      '所在段落：$paragraph\n'
      '句译文：${translation == null || translation.isEmpty ? '（无）' : translation}\n'
      '请解释查询词在本句语境中的含义。';
}

/// SSE/普通 JSON 响应中的一条增量。
@immutable
class ChatDelta {
  const ChatDelta({
    this.content,
    this.reasoning,
    this.model,
    this.done = false,
  });

  final String? content;
  final String? reasoning;
  final String? model;
  final bool done;
}

/// 解析一行 SSE 数据。
///
/// 空行、`:` 注释、非 `data:` 行返回 null；`data: [DONE]` 返回
/// `done = true`；其余 `data:` 行必须是合法 JSON。
ChatDelta? parseSseDataLine(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty || trimmed.startsWith(':')) return null;
  if (!trimmed.startsWith('data:')) return null;
  final data = trimmed.substring('data:'.length).trim();
  if (data.isEmpty) return null;
  if (data == '[DONE]') return const ChatDelta(done: true);

  final decoded = jsonDecode(data);
  if (decoded is! Map) {
    throw const FormatException('SSE data 不是 JSON 对象');
  }
  final model = decoded['model'] is String ? decoded['model'] as String : null;
  final choices = decoded['choices'];
  if (choices is! List || choices.isEmpty) {
    return ChatDelta(model: model);
  }
  final first = choices.first;
  if (first is! Map) {
    throw const FormatException('SSE choices 结构无效');
  }
  final delta = first['delta'];
  if (delta is! Map) {
    return ChatDelta(model: model);
  }
  return ChatDelta(
    content: _nonEmptyString(delta['content']),
    reasoning:
        _nonEmptyString(delta['reasoning_content']) ??
        _nonEmptyString(delta['reasoning']),
    model: model,
  );
}

/// 解析忽略 `stream` 的普通 JSON chat completion 响应。
ChatDelta parseJsonCompletion(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map) {
    throw const FormatException('响应不是 JSON 对象');
  }
  final model = decoded['model'] is String ? decoded['model'] as String : null;
  final choices = decoded['choices'];
  if (choices is! List || choices.isEmpty) {
    throw const FormatException('响应缺少 choices');
  }
  final first = choices.first;
  if (first is! Map) {
    throw const FormatException('响应 choices 结构无效');
  }
  final message = first['message'];
  if (message is! Map || message['content'] is! String) {
    throw const FormatException('响应缺少 message.content');
  }
  return ChatDelta(
    content: message['content'] as String,
    reasoning:
        _nonEmptyString(message['reasoning_content']) ??
        _nonEmptyString(message['reasoning']),
    model: model,
    done: true,
  );
}

String? _nonEmptyString(Object? value) {
  if (value is! String) return null;
  return value.isEmpty ? null : value;
}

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
