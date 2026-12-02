import 'dart:convert';

import 'package:flutter/foundation.dart';

const String _contextToken = '【本句语境释义】';
const String _morphologyToken = '【构词方法】';
const String _usageToken = '【常用用法】';

const List<String> _sectionTokens = [
  _contextToken,
  _morphologyToken,
  _usageToken,
];

/// 释义正文的完整/流式解析结果。
@immutable
class ParsedExplanation {
  const ParsedExplanation({
    required this.lemma,
    required this.contextMeaning,
    this.morphology,
    this.usage,
  });

  final String lemma;
  final String contextMeaning;
  final String? morphology;
  final String? usage;

  bool get hasMorphology => morphology?.trim().isNotEmpty ?? false;

  bool get hasUsage => usage?.trim().isNotEmpty ?? false;
}

/// 完整解析模型输出。
///
/// 正文为空或 `【本句语境释义】` 节为空时抛出 [FormatException]，由调用方
/// 视为响应格式异常且不写缓存。
ParsedExplanation parseExplanation(
  String content, {
  required String fallbackLemma,
}) {
  final parsed = _parse(content, fallbackLemma: fallbackLemma);
  if (parsed.contextMeaning.trim().isEmpty) {
    throw const FormatException('释义正文为空');
  }
  return parsed;
}

/// 流式解析：节未闭合、首行未完成时都不抛错，允许暂时为空。
ParsedExplanation parseExplanationPartial(
  String content, {
  required String fallbackLemma,
}) => _parse(content, fallbackLemma: fallbackLemma);

ParsedExplanation _parse(String content, {required String fallbackLemma}) {
  final lines = content
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .split('\n')
      .where((line) => !line.trimLeft().startsWith('```'))
      .toList(growable: false);

  var lemma = fallbackLemma.trim();
  var start = 0;
  if (lines.isNotEmpty) {
    final header = _lemmaHeader(lines.first);
    if (header != null) {
      if (header.isNotEmpty) lemma = header;
      start = 1;
    }
  }

  final sections = <String, StringBuffer>{};
  final rawBody = lines.skip(start).join('\n');
  String? currentToken;
  for (var index = start; index < lines.length; index++) {
    final trimmed = lines[index].trim();
    final token = _sectionTokenForLine(trimmed);
    if (token != null) {
      currentToken = token;
      sections.putIfAbsent(token, StringBuffer.new);
      if (trimmed.startsWith(token)) {
        final rest = trimmed.substring(token.length).trim();
        if (rest.isNotEmpty) {
          _appendLine(sections[token]!, rest);
        }
      }
      continue;
    }
    if (currentToken != null) {
      _appendLine(sections[currentToken]!, lines[index]);
    }
  }

  String? sectionText(String token) {
    final buffer = sections[token];
    if (buffer == null) return null;
    final text = _clean(buffer.toString());
    return text.isEmpty ? null : text;
  }

  final contextMeaning = sections.containsKey(_contextToken)
      ? (sectionText(_contextToken) ?? '')
      : _clean(rawBody);

  return ParsedExplanation(
    lemma: lemma.isEmpty ? fallbackLemma.trim() : lemma,
    contextMeaning: contextMeaning,
    morphology: sectionText(_morphologyToken),
    usage: sectionText(_usageToken),
  );
}

void _appendLine(StringBuffer buffer, String line) {
  if (buffer.isEmpty) {
    buffer.write(line);
  } else {
    buffer
      ..write('\n')
      ..write(line);
  }
}

String _clean(String value) => value.trim();

/// 返回首行词条原形；`null` 表示首行不是元数据，应保留为正文。
/// 空串表示已识别出元数据行但值尚未输出。
String? _lemmaHeader(String line) {
  final trimmed = line.trim();
  if (trimmed.isEmpty) return null;

  if (trimmed.startsWith('词条原形') || '词条原形'.startsWith(trimmed)) {
    final match = RegExp(r'^词条原形\s*[：:]?\s*(.*)$').firstMatch(trimmed);
    return match?.group(1)?.trim() ?? '';
  }

  if (trimmed.startsWith('{') && _looksLikeJsonLemma(trimmed)) {
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map && decoded['lemma'] is String) {
        return (decoded['lemma'] as String).trim();
      }
    } on FormatException {
      // 流式未完成，继续尝试提取部分值。
    }
    final match = RegExp(r'"lemma"\s*:\s*"((?:[^"\\]|\\.)*)')
        .firstMatch(trimmed);
    if (match == null) return '';
    final raw = match.group(1) ?? '';
    try {
      return (jsonDecode('"$raw"') as String).trim();
    } on FormatException {
      return raw.trim();
    }
  }

  return null;
}

bool _looksLikeJsonLemma(String value) {
  const prefix = '{"lemma"';
  final compact = value.replaceAll(RegExp(r'\s+'), '');
  return prefix.startsWith(compact) || compact.startsWith(prefix);
}

String? _sectionTokenForLine(String line) {
  for (final token in _sectionTokens) {
    if (line.startsWith(token)) return token;
  }
  for (final token in _sectionTokens) {
    if (line.length >= 2 && token.startsWith(line)) return token;
  }
  return null;
}
