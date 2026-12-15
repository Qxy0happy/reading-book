import 'dart:async';

import 'package:flutter/foundation.dart';

import '../ai/ai_request.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import '../shared/ids.dart';
import 'question_chat_prompt.dart';

/// 单道题的讲题对话状态机。
class QuestionChatController extends ChangeNotifier {
  QuestionChatController({
    required this.content,
    required this.question,
    required this.chatRepository,
    required this.aiRequest,
  });

  final PassageContent content;
  final Question question;
  final QuestionChatRepository chatRepository;
  final AiRequestRunner aiRequest;

  List<QuestionChatMessage> messages = const [];
  bool isLoading = true;
  bool isStreaming = false;
  String streamingText = '';
  String? errorMessage;
  bool hasUsableConfig = false;
  bool configChecked = false;
  String? configError;

  StreamSubscription<List<QuestionChatMessage>>? _messagesSubscription;
  AiRequestHandle? _request;
  bool _completed = false;
  bool _disposed = false;

  Future<void> load() async {
    _messagesSubscription = chatRepository
        .watchMessages(content.passage.key, question.number)
        .listen(
          (value) {
            if (_disposed) return;
            messages = value;
            isLoading = false;
            _notify();
          },
          onError: (Object error) {
            if (_disposed) return;
            isLoading = false;
            errorMessage = '无法读取对话记录：$error';
            _notify();
          },
        );
    await refreshConfig();
  }

  Future<void> refreshConfig() async {
    final resolution = await aiRequest.resolveConfig();
    if (_disposed) return;
    switch (resolution) {
      case AiConfigReady():
        hasUsableConfig = true;
        configError = null;
      case AiConfigMissing():
        hasUsableConfig = false;
        configError = null;
      case AiConfigSecureStorageUnavailable() || AiConfigLoadFailed():
        hasUsableConfig = false;
        configError = resolution.configError;
    }
    configChecked = true;
    _notify();
  }

  Future<void> send(String userText) async {
    final text = userText.trim();
    if (_disposed || isStreaming || text.isEmpty) return;
    final history = List<QuestionChatMessage>.from(messages);

    final resolution = await aiRequest.resolveConfig();
    if (_disposed) return;
    final ActiveAiConfig? active;
    switch (resolution) {
      case AiConfigReady(active: final resolved):
        active = resolved;
        hasUsableConfig = true;
      case AiConfigMissing():
        active = null;
        hasUsableConfig = false;
        _setError('没有可用的 API 方案或 Key');
      case AiConfigSecureStorageUnavailable() || AiConfigLoadFailed():
        active = null;
        _setError(resolution.failureMessage!);
    }
    if (_disposed || active == null) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final userMessage = QuestionChatMessage(
      id: newId(),
      passageKey: content.passage.key,
      questionNumber: question.number,
      role: QuestionChatRole.user,
      content: text,
      modelName: null,
      createdAt: now,
    );
    try {
      await chatRepository.append(userMessage);
    } catch (error) {
      _setError('无法保存对话：$error');
      return;
    }
    if (_disposed) return;

    isStreaming = true;
    streamingText = '';
    errorMessage = null;
    _completed = false;
    _notify();

    final requestMessages = buildQuestionChatMessages(
      content: content,
      question: question,
      history: history,
      userMessage: text,
    );

    _request = aiRequest.start(
      active: active,
      request: AiChatRequest(messages: requestMessages),
      listener: AiRequestListener(
        onEvent: _onStreamEvent,
        onError: _onStreamError,
        onDone: _onStreamDone,
      ),
    );
  }

  void stop() {
    if (_disposed || !isStreaming) return;
    isStreaming = false;
    streamingText = '';
    _cancelRequest();
    _notify();
  }

  Future<void> clear() async {
    if (_disposed) return;
    stop();
    try {
      await chatRepository.clear(content.passage.key, question.number);
    } catch (error) {
      _setError('无法清空对话：$error');
      return;
    }
    if (_disposed) return;
    messages = const [];
    streamingText = '';
    errorMessage = null;
    _notify();
  }

  void clearError() {
    if (_disposed || errorMessage == null) return;
    errorMessage = null;
    _notify();
  }

  void _onStreamEvent(AiStreamEvent event) {
    if (_disposed) return;
    switch (event) {
      case AiReasoningDelta():
        return;
      case AiContentDelta(:final text):
        if (text.isEmpty) return;
        streamingText += text;
        _notify();
      case AiStreamCompleted(:final content, :final modelName):
        _completed = true;
        isStreaming = false;
        final answer = content.trim().isEmpty ? streamingText.trim() : content;
        if (answer.isEmpty) {
          _setError('模型没有返回内容');
          return;
        }
        unawaited(_saveAssistant(answer, modelName));
    }
  }

  Future<void> _saveAssistant(String answer, String modelName) async {
    try {
      await chatRepository.append(
        QuestionChatMessage(
          id: newId(),
          passageKey: content.passage.key,
          questionNumber: question.number,
          role: QuestionChatRole.assistant,
          content: answer,
          modelName: modelName.isEmpty ? null : modelName,
          createdAt: DateTime.now().millisecondsSinceEpoch,
        ),
      );
    } catch (error) {
      if (_disposed) return;
      _setError('无法保存回答：$error');
      return;
    }
    if (_disposed) return;
    streamingText = '';
    _notify();
  }

  void _onStreamError(String message) {
    if (_disposed) return;
    _setError(message);
  }

  void _onStreamDone() {
    if (_disposed || !isStreaming || _completed) return;
    _setError('响应格式异常');
  }

  void _setError(String message) {
    if (_disposed) return;
    isStreaming = false;
    streamingText = '';
    errorMessage = message;
    _cancelRequest();
    _notify();
  }

  void _cancelRequest() {
    final request = _request;
    _request = null;
    if (request != null) unawaited(request.cancel());
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelRequest();
    unawaited(_messagesSubscription?.cancel());
    _messagesSubscription = null;
    super.dispose();
  }
}
