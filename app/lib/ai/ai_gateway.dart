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

  /// 流式请求语境释义。
  ///
  /// 订阅取消时立即关闭 HTTP 流与 client，不再产生事件。错误以
  /// [AiException] 的形式只发送一次。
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
    final runner = _StreamRunner(
      gateway: this,
      baseUrl: baseUrl,
      apiKey: apiKey,
      model: model,
      thinkingEffort: thinkingEffort,
      messages: [
        {'role': 'system', 'content': buildExplanationSystemPrompt()},
        {
          'role': 'user',
          'content': buildExplanationUserPrompt(
            query: query,
            sentence: sentence,
            paragraph: paragraph,
            sentenceTranslation: sentenceTranslation,
          ),
        },
      ],
    );
    return runner.stream;
  }

  /// 通用多轮流式 chat；消息顺序由调用方决定，本方法不注入提示词。
  Stream<AiStreamEvent> streamChat({
    required String baseUrl,
    required String apiKey,
    required String model,
    required ThinkingEffort thinkingEffort,
    required List<Map<String, String>> messages,
    int? maxTokens,
  }) {
    final runner = _StreamRunner(
      gateway: this,
      baseUrl: baseUrl,
      apiKey: apiKey,
      model: model,
      thinkingEffort: thinkingEffort,
      messages: List<Map<String, String>>.unmodifiable(messages),
      maxTokens: maxTokens,
    );
    return runner.stream;
  }
}

sealed class AiStreamEvent {
  const AiStreamEvent();
}

class AiReasoningDelta extends AiStreamEvent {
  const AiReasoningDelta(this.text);

  final String text;
}

class AiContentDelta extends AiStreamEvent {
  const AiContentDelta(this.text, {this.reasoningDuration});

  final String text;

  /// 首个正文 delta 非 null：请求开始到该 delta 的耗时。
  final Duration? reasoningDuration;
}

class AiStreamCompleted extends AiStreamEvent {
  const AiStreamCompleted({
    required this.content,
    required this.reasoning,
    required this.modelName,
    required this.reasoningDuration,
  });

  final String content;
  final String reasoning;
  final String modelName;
  final Duration reasoningDuration;
}

class _StreamRunner {
  _StreamRunner({
    required this.gateway,
    required this.baseUrl,
    required this.apiKey,
    required this.model,
    required this.thinkingEffort,
    required this.messages,
    this.maxTokens,
  }) {
    _controller = StreamController<AiStreamEvent>(
      onListen: () {
        _stopwatch.start();
        unawaited(_run());
      },
      onCancel: _shutdown,
    );
  }

  final AiGateway gateway;
  final String baseUrl;
  final String apiKey;
  final String model;
  final ThinkingEffort thinkingEffort;
  final List<Map<String, String>> messages;
  final int? maxTokens;

  late final StreamController<AiStreamEvent> _controller;
  final Stopwatch _stopwatch = Stopwatch();

  http.Client? _client;
  StreamSubscription<String>? _subscription;
  Timer? _firstByteTimer;
  Timer? _idleTimer;
  Timer? _totalTimer;
  Completer<void>? _readDone;
  bool _closed = false;
  bool _completed = false;
  bool _contentStarted = false;
  bool _sawDone = false;

  String _content = '';
  String _reasoning = '';
  String? _model;
  Duration? _reasoningDuration;

  Stream<AiStreamEvent> get stream => _controller.stream;

  Future<void> _run() async {
    _firstByteTimer = Timer(
      gateway.connectTimeout,
      () => _fail(AiException(kind: AiErrorKind.timeout, message: '请求超时')),
    );
    _totalTimer = Timer(
      gateway.totalTimeout,
      () => _fail(AiException(kind: AiErrorKind.timeout, message: '请求超时')),
    );

    try {
      final client = _client = gateway._clientFactory();
      final request = http.Request('POST', chatCompletionsUri(baseUrl))
        ..headers.addAll({
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
          'Accept': 'text/event-stream',
        })
        ..body = jsonEncode(
          buildChatCompletionBody(
            model: model,
            messages: messages,
            stream: true,
            thinkingEffort: thinkingEffort,
            maxTokens: maxTokens,
          ),
        );

      final response = await client
          .send(request)
          .timeout(gateway.connectTimeout);
      if (_closed) return;

      if (response.statusCode < 200 || response.statusCode >= 300) {
        _firstByteTimer?.cancel();
        final body = await response.stream.bytesToString().timeout(
          gateway.connectTimeout,
        );
        _fail(mapHttpError(response.statusCode, body, apiKey: apiKey));
        return;
      }

      final contentType = response.headers['content-type']?.toLowerCase() ?? '';
      if (contentType.contains('application/json')) {
        final body = await response.stream.bytesToString().timeout(
          gateway.connectTimeout,
        );
        if (_closed) return;
        _firstByteTimer?.cancel();
        _consumeJson(body);
        return;
      }

      final buffer = StringBuffer();
      final readDone = _readDone = Completer<void>();
      _subscription = response.stream
          .transform(utf8.decoder)
          .listen(
            (chunk) {
              if (_closed) return;
              _firstByteTimer?.cancel();
              _resetIdle();
              buffer.write(chunk);
              _drainLines(buffer);
            },
            onError: (Object error, StackTrace stackTrace) {
              if (!readDone.isCompleted) {
                readDone.completeError(error, stackTrace);
              }
            },
            onDone: () {
              if (!_closed) {
                _drainLines(buffer, flush: true);
              }
              if (!readDone.isCompleted) readDone.complete();
            },
            cancelOnError: true,
          );
      await readDone.future;
      if (!_closed) {
        if (_sawDone) {
          _finish();
        } else {
          _fail(const AiException(kind: AiErrorKind.format, message: '响应格式异常'));
        }
      }
    } on AiException catch (error) {
      _fail(error);
    } on TimeoutException catch (error) {
      _fail(
        AiException(kind: AiErrorKind.timeout, message: '请求超时', cause: error),
      );
    } on SocketException catch (error) {
      _fail(
        AiException(kind: AiErrorKind.network, message: '无法连接网络', cause: error),
      );
    } on http.ClientException catch (error) {
      _fail(
        AiException(
          kind: AiErrorKind.network,
          message: error.message,
          cause: error,
        ),
      );
    } on FormatException catch (error) {
      _fail(
        AiException(kind: AiErrorKind.format, message: '响应格式异常', cause: error),
      );
    } catch (error) {
      _fail(
        AiException(
          kind: AiErrorKind.unknown,
          message: '请求失败：$error',
          cause: error,
        ),
      );
    }
  }

  void _drainLines(StringBuffer buffer, {bool flush = false}) {
    if (_closed) return;
    var text = buffer.toString();
    var newline = text.indexOf('\n');
    while (newline >= 0) {
      final line = text.substring(0, newline);
      text = text.substring(newline + 1);
      _handleLine(line);
      if (_closed) return;
      newline = text.indexOf('\n');
    }
    buffer
      ..clear()
      ..write(text);
    if (flush && text.isNotEmpty) {
      final line = text;
      buffer.clear();
      _handleLine(line);
    }
  }

  void _handleLine(String line) {
    if (_closed) return;
    final ChatDelta? delta;
    try {
      delta = parseSseDataLine(line);
    } on FormatException {
      _fail(const AiException(kind: AiErrorKind.format, message: '响应格式异常'));
      return;
    }
    if (delta == null) return;

    _model = delta.model ?? _model;
    if (delta.done) {
      _sawDone = true;
      _finish();
      return;
    }
    final reasoning = delta.reasoning;
    if (reasoning != null && reasoning.isNotEmpty) {
      _reasoning += reasoning;
      _add(AiReasoningDelta(reasoning));
      if (_closed) return;
    }
    final content = delta.content;
    if (content != null && content.isNotEmpty) {
      final duration = _contentStarted
          ? null
          : (_reasoningDuration = _stopwatch.elapsed);
      _contentStarted = true;
      _content += content;
      _add(AiContentDelta(content, reasoningDuration: duration));
    }
  }

  void _consumeJson(String body) {
    final delta = parseJsonCompletion(body);
    _model = delta.model ?? _model;
    if (delta.reasoning != null) {
      _reasoning += delta.reasoning!;
      _add(AiReasoningDelta(delta.reasoning!));
    }
    final content = delta.content;
    if (content != null && content.isNotEmpty) {
      final duration = delta.reasoning == null
          ? null
          : (_reasoningDuration = _stopwatch.elapsed);
      _contentStarted = true;
      _content = content;
      _add(AiContentDelta(content, reasoningDuration: duration));
    }
    _finish();
  }

  void _add(AiStreamEvent event) {
    if (!_closed && !_controller.isClosed) {
      _controller.add(event);
    }
  }

  void _resetIdle() {
    _idleTimer?.cancel();
    if (_closed) return;
    _idleTimer = Timer(
      gateway.idleTimeout,
      () => _fail(AiException(kind: AiErrorKind.timeout, message: '请求超时')),
    );
  }

  void _finish() {
    if (_closed || _completed) return;
    _completed = true;
    _add(
      AiStreamCompleted(
        content: _content,
        reasoning: _reasoning,
        modelName: _model ?? model,
        reasoningDuration: _reasoningDuration ?? _stopwatch.elapsed,
      ),
    );
    _shutdown();
  }

  void _fail(AiException error) {
    if (_closed) return;
    _shutdown(error: error);
  }

  void _shutdown({AiException? error}) {
    if (_closed) return;
    _closed = true;
    _firstByteTimer?.cancel();
    _idleTimer?.cancel();
    _totalTimer?.cancel();
    _subscription?.cancel();
    _subscription = null;
    _client?.close();
    _client = null;
    final done = _readDone;
    if (done != null && !done.isCompleted) done.complete();
    if (!_controller.isClosed) {
      if (error != null) _controller.addError(error);
      _controller.close();
    }
  }
}
