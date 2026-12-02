import 'dart:async';

import 'package:flutter/foundation.dart';

import '../ai/ai_gateway.dart';
import '../ai/ai_protocol.dart';
import '../ai/explanation_parser.dart';
import '../data/ai/secret_store.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import '../shared/ids.dart';
import 'text_selection.dart';

enum ExplanationPhase {
  loading,
  cacheHit,
  streaming,
  completed,
  error,
  unconfigured,
  stale,
}

/// 释义弹层状态机。
class ExplanationController extends ChangeNotifier {
  ExplanationController({
    required this.query,
    required this.aiConfigRepository,
    required this.gateway,
    required this.contentVersion,
    this.cacheRepository,
    this.vocabularyRepository,
    this.entry,
    this.cachedOnly = false,
  });

  final TextSelectionInfo query;
  final AiConfigRepository aiConfigRepository;
  final AiGateway gateway;
  final String contentVersion;
  final ExplanationCacheRepository? cacheRepository;
  final VocabularyRepository? vocabularyRepository;

  /// 由生词本条目打开时传入；缓存缺失/过期时进入 stale，重新生成成功后同步条目。
  final VocabularyEntry? entry;

  /// 由生词下划线点击打开时为 true：只查缓存，不自动发起请求。
  final bool cachedOnly;

  ExplanationPhase phase = ExplanationPhase.loading;
  ParsedExplanation? partial;
  Explanation? explanation;
  String? errorMessage;
  String? statusLabel;
  String? modelName;
  String reasoningText = '';
  Duration? reasoningDuration;
  bool reasoningExpanded = true;
  bool isStreaming = false;
  bool hasUsableConfig = false;
  bool isStarred = false;
  bool starBusy = false;

  ActiveAiConfig? _active;
  Explanation? _previousExplanation;
  StreamSubscription<AiStreamEvent>? _subscription;
  String _content = '';
  bool _started = false;
  bool _completed = false;
  bool _disposed = false;

  bool get hasReasoning => reasoningText.trim().isNotEmpty;

  /// 只有完整缓存可用且不在流式/提交星标期间才允许加入生词本。
  bool get canStar =>
      !_disposed &&
      !isStreaming &&
      !starBusy &&
      vocabularyRepository != null &&
      explanation != null &&
      (phase == ExplanationPhase.cacheHit ||
          phase == ExplanationPhase.completed);

  /// 生词本 stale 时也允许重新生成；cachedOnly（下划线点击）始终不允许。
  bool get canRegenerate =>
      !_disposed &&
      !isStreaming &&
      !cachedOnly &&
      hasUsableConfig &&
      _active != null &&
      query.sentenceKey.isNotEmpty &&
      (phase == ExplanationPhase.cacheHit ||
          phase == ExplanationPhase.completed ||
          phase == ExplanationPhase.stale);

  String get _fallbackLemma {
    final normalized = query.normalizedText.trim();
    return normalized.isEmpty ? query.selectedText : normalized;
  }

  /// 幂等：重复调用不会重新请求。
  Future<void> start() async {
    if (_disposed || _started) return;
    _started = true;
    _completed = false;
    phase = ExplanationPhase.loading;
    errorMessage = null;
    statusLabel = null;
    explanation = null;
    partial = null;
    isStarred = false;
    starBusy = false;
    _previousExplanation = null;
    _notify();

    final cached = await _findCached();
    if (_disposed) return;
    if (cached != null && cached.contentVersion == contentVersion) {
      _applyCached(cached);
      await _refreshStarState();
      if (_disposed) return;
      _notify();
      // 只为判断能否重新生成而探测方案，不发起请求，也不影响缓存展示。
      await _probeConfig();
      return;
    }
    if (entry != null) {
      // 生词本条目：缺失/过期都不自动请求，只探测方案以启用「重新生成」。
      await _probeConfig();
      if (_disposed) return;
      _setStale(cached == null ? '缓存已失效' : '内容已更新');
      return;
    }
    if (cachedOnly) {
      _setStale('缓存已失效');
      return;
    }

    final ActiveAiConfig? active;
    try {
      active = await aiConfigRepository.loadActive();
    } on SecretStoreException catch (error) {
      _setUnconfigured('无法访问系统安全存储：${error.message}');
      return;
    } catch (error) {
      _setError('无法读取 API 方案：$error');
      return;
    }
    if (_disposed) return;
    if (active == null) {
      _setUnconfigured();
      return;
    }

    _active = active;
    hasUsableConfig = true;
    await _beginStream(active);
  }

  Future<void> retry() async {
    if (_disposed) return;
    await _cancelStream();
    _started = false;
    _completed = false;
    reasoningText = '';
    reasoningDuration = null;
    reasoningExpanded = true;
    partial = null;
    explanation = null;
    _content = '';
    await start();
  }

  /// 重新生成：旧缓存保持不动，只有新结果完整解析并保存成功后才替换。
  Future<void> regenerate() async {
    if (!canRegenerate) return;
    var active = _active;
    if (active == null) {
      await _probeConfig();
      active = _active;
      if (_disposed || active == null) return;
    }

    _completed = false;
    _previousExplanation = explanation;
    explanation = null;
    _content = '';
    await _beginStream(active);
  }

  void toggleReasoning() {
    if (_disposed || !hasReasoning) return;
    reasoningExpanded = !reasoningExpanded;
    _notify();
  }

  Future<void> toggleStar() async {
    if (!canStar) return;
    final repository = vocabularyRepository;
    final explanation = this.explanation;
    if (repository == null || explanation == null) return;

    starBusy = true;
    _notify();
    try {
      final existing = await repository.find(
        passageKey: query.passageKey,
        sentenceKey: query.sentenceKey,
        normalizedText: query.normalizedText,
      );
      if (_disposed) return;
      if (existing != null) {
        await repository.remove(
          passageKey: query.passageKey,
          sentenceKey: query.sentenceKey,
          normalizedText: query.normalizedText,
        );
      } else {
        final now = DateTime.now().millisecondsSinceEpoch;
        await repository.save(
          VocabularyEntry(
            id: newId(),
            passageKey: query.passageKey,
            sentenceKey: query.sentenceKey,
            paragraphKey: query.paragraphKey,
            selectedText: query.selectedText,
            normalizedText: query.normalizedText,
            startOffset: query.startOffset,
            endOffset: query.endOffset,
            status: VocabularyStatus.learning,
            contentVersion: contentVersion,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
      if (_disposed) return;
      isStarred = existing == null;
    } catch (error) {
      debugPrint('更新生词失败：$error');
    } finally {
      if (!_disposed) {
        starBusy = false;
        _notify();
      }
    }
  }

  Future<void> _refreshStarState() async {
    final repository = vocabularyRepository;
    if (repository == null) {
      isStarred = false;
      return;
    }
    try {
      final existing = await repository.find(
        passageKey: query.passageKey,
        sentenceKey: query.sentenceKey,
        normalizedText: query.normalizedText,
      );
      if (_disposed) return;
      isStarred = existing != null;
    } catch (error) {
      debugPrint('读取生词状态失败：$error');
    }
  }

  Future<Explanation?> _findCached() async {
    final repository = cacheRepository;
    if (repository == null) return null;
    try {
      return await repository.find(
        passageKey: query.passageKey,
        sentenceKey: query.sentenceKey,
        normalizedText: query.normalizedText,
      );
    } catch (error) {
      debugPrint('读取释义缓存失败，按未命中处理：$error');
      return null;
    }
  }

  void _applyCached(Explanation cached) {
    phase = ExplanationPhase.cacheHit;
    statusLabel = '缓存命中';
    modelName = cached.modelName;
    explanation = cached;
    partial = ParsedExplanation(
      lemma: cached.lemma,
      contextMeaning: cached.contextMeaning,
      morphology: cached.morphology,
      usage: cached.usage,
    );
    reasoningText = cached.reasoning ?? '';
    reasoningDuration = cached.reasoningMs == null
        ? null
        : Duration(milliseconds: cached.reasoningMs!);
    reasoningExpanded = false;
    isStreaming = false;
    errorMessage = null;
  }

  Future<void> _probeConfig() async {
    try {
      final active = await aiConfigRepository.loadActive();
      if (_disposed) return;
      _active = active;
      hasUsableConfig = active != null;
    } on SecretStoreException catch (error) {
      if (_disposed) return;
      _active = null;
      hasUsableConfig = false;
      debugPrint('读取 API 方案失败：${error.message}');
    } catch (error) {
      if (_disposed) return;
      _active = null;
      hasUsableConfig = false;
      debugPrint('读取 API 方案失败：$error');
    }
    _notify();
  }

  Future<void> _beginStream(ActiveAiConfig active) async {
    _completed = false;
    phase = ExplanationPhase.streaming;
    statusLabel = '实时生成';
    isStreaming = true;
    errorMessage = null;
    modelName = active.config.model;
    partial = null;
    explanation = null;
    reasoningText = '';
    reasoningDuration = null;
    reasoningExpanded = true;
    _content = '';
    _notify();

    try {
      _subscription = gateway
          .streamExplanation(
            baseUrl: active.config.baseUrl,
            apiKey: active.apiKey,
            model: active.config.model,
            thinkingEffort: active.config.thinkingEffort,
            query: query.selectedText,
            sentence: query.sentenceText,
            paragraph: query.paragraphText,
            sentenceTranslation: query.sentenceTranslation,
          )
          .listen(
            _onEvent,
            onError: _onStreamError,
            onDone: _onStreamDone,
            cancelOnError: true,
          );
    } catch (error) {
      _setError(_messageFor(error));
    }
  }

  void _onEvent(AiStreamEvent event) {
    if (_disposed) return;
    switch (event) {
      case AiReasoningDelta(:final text):
        if (text.isEmpty) return;
        reasoningText += text;
        _notify();
      case AiContentDelta(:final text, :final reasoningDuration):
        if (reasoningDuration != null) {
          this.reasoningDuration = reasoningDuration;
          reasoningExpanded = false;
        }
        _content += text;
        partial = parseExplanationPartial(
          _content,
          fallbackLemma: _fallbackLemma,
        );
        _notify();
      case AiStreamCompleted():
        unawaited(_complete(event));
    }
  }

  Future<void> _complete(AiStreamCompleted event) async {
    if (_disposed || _completed) return;
    _completed = true;
    final content = event.content.isNotEmpty ? event.content : _content;
    final reasoning = event.reasoning.isNotEmpty
        ? event.reasoning
        : reasoningText;
    reasoningText = reasoning;
    reasoningDuration = event.reasoningDuration;
    modelName = event.modelName.isNotEmpty ? event.modelName : modelName;

    final ParsedExplanation parsed;
    try {
      parsed = parseExplanation(content, fallbackLemma: _fallbackLemma);
    } on FormatException catch (error) {
      _setError('响应格式异常：${error.message.isEmpty ? '释义正文为空' : error.message}');
      return;
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final config = _active?.config;
    final result = Explanation(
      id: newId(),
      passageKey: query.passageKey,
      sentenceKey: query.sentenceKey,
      paragraphKey: query.paragraphKey,
      selectedText: query.selectedText,
      normalizedText: query.normalizedText,
      lemma: parsed.lemma,
      contextMeaning: parsed.contextMeaning,
      morphology: parsed.morphology,
      usage: parsed.usage,
      reasoning: reasoning.trim().isEmpty ? null : reasoning,
      reasoningMs: reasoning.trim().isEmpty
          ? null
          : reasoningDuration?.inMilliseconds,
      modelName: modelName ?? config?.model ?? '',
      thinkingEffort: config?.thinkingEffort ?? ThinkingEffort.defaultEffort,
      contentVersion: contentVersion,
      createdAt: now,
      updatedAt: now,
    );

    final repository = cacheRepository;
    if (repository != null) {
      try {
        await repository.save(result);
      } catch (error) {
        if (_disposed) return;
        _setError('无法写入释义缓存：$error');
        return;
      }
    }
    if (_disposed) return;

    final currentEntry = entry;
    final vocabulary = vocabularyRepository;
    if (currentEntry != null && vocabulary != null) {
      final normalized = query.normalizedText.trim();
      if (normalized.isNotEmpty && normalized != currentEntry.normalizedText) {
        debugPrint(
          '生词重新生成的查询词与条目键不一致，保留原条目键：'
          '${currentEntry.normalizedText} != $normalized',
        );
      }
      try {
        await vocabulary.save(
          currentEntry.copyWith(
            startOffset: query.startOffset,
            endOffset: query.endOffset,
            contentVersion: contentVersion,
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      } catch (error) {
        debugPrint('更新生词偏移失败：$error');
      }
    }
    if (_disposed) return;

    _previousExplanation = null;
    partial = parsed;
    explanation = result;
    phase = ExplanationPhase.completed;
    statusLabel = '实时生成';
    isStreaming = false;
    _cancelSubscription();
    await _refreshStarState();
    if (_disposed) return;
    _notify();
  }

  void _onStreamError(Object error, StackTrace stackTrace) {
    if (_disposed) return;
    _setError(_messageFor(error));
  }

  void _onStreamDone() {
    if (_disposed || _completed || phase != ExplanationPhase.streaming) return;
    if (_content.trim().isEmpty) {
      _setError('响应格式异常');
      return;
    }
    unawaited(
      _complete(
        AiStreamCompleted(
          content: _content,
          reasoning: reasoningText,
          modelName: modelName ?? '',
          reasoningDuration: reasoningDuration ?? Duration.zero,
        ),
      ),
    );
  }

  String _messageFor(Object error) {
    if (error is AiException) return error.userMessage;
    return '请求失败：$error';
  }

  void _setStale(String message) {
    if (_disposed) return;
    phase = ExplanationPhase.stale;
    errorMessage = message;
    statusLabel = null;
    isStreaming = false;
    explanation = null;
    partial = null;
    _notify();
  }

  void _setUnconfigured([String? message]) {
    if (_disposed) return;
    phase = ExplanationPhase.unconfigured;
    errorMessage = message;
    statusLabel = null;
    isStreaming = false;
    hasUsableConfig = false;
    _notify();
  }

  void _setError(String message) {
    if (_disposed) return;
    final previous = _previousExplanation;
    _previousExplanation = null;
    if (previous != null) {
      explanation = previous;
      partial = ParsedExplanation(
        lemma: previous.lemma,
        contextMeaning: previous.contextMeaning,
        morphology: previous.morphology,
        usage: previous.usage,
      );
      modelName = previous.modelName;
      reasoningText = previous.reasoning ?? '';
      reasoningDuration = previous.reasoningMs == null
          ? null
          : Duration(milliseconds: previous.reasoningMs!);
      reasoningExpanded = false;
    }
    phase = ExplanationPhase.error;
    errorMessage = message;
    statusLabel = null;
    isStreaming = false;
    _cancelSubscription();
    _notify();
  }

  void _cancelSubscription() {
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) {
      unawaited(subscription.cancel());
    }
  }

  Future<void> _cancelStream() async {
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelSubscription();
    super.dispose();
  }
}
