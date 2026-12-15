import 'dart:async';

import 'package:flutter/foundation.dart';

import '../ai/ai_request.dart';
import '../ai/explanation_parser.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import '../shared/ids.dart';
import '../vocabulary/vocabulary_entry_state.dart';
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
    required this.aiRequest,
    required this.contentVersion,
    this.explanationStore,
    this.entry,
  });

  final TextSelectionInfo query;
  final AiRequestRunner aiRequest;
  final String contentVersion;
  final ExplanationStore? explanationStore;

  /// 从生词本或正文下划线打开时传入；缓存缺失或版本过旧时进入 stale，
  /// 不自动请求，重新生成成功后同步条目偏移与内容版本。
  final VocabularyEntry? entry;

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
  AiRequestHandle? _request;
  final Stopwatch _reasoningStopwatch = Stopwatch();
  String _content = '';
  bool _started = false;
  bool _completed = false;
  bool _disposed = false;

  bool get hasReasoning => reasoningText.trim().isNotEmpty;

  /// 缓存与生词共用键：生词本条目优先使用条目自身的键。
  ExplanationKey get _entryKey => entry == null
      ? query.explanationKey
      : ExplanationKey.fromVocabularyEntry(entry!);

  /// 完整缓存或 stale 生词已加入生词本时才允许星标；
  /// stale 时只能移除，不能新增。
  bool get canStar {
    if (_disposed || isStreaming || starBusy || explanationStore == null) {
      return false;
    }
    if (phase == ExplanationPhase.stale) {
      return entry != null && isStarred;
    }
    return explanation != null &&
        (phase == ExplanationPhase.cacheHit ||
            phase == ExplanationPhase.completed);
  }

  /// 缓存命中、完成与 stale 生词都允许手动重新生成；打开时不自动请求。
  bool get canRegenerate =>
      !_disposed &&
      !isStreaming &&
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

    final lookup = await _loadLookup();
    if (_disposed) return;
    isStarred = lookup?.vocabularyEntry != null;
    final cached = lookup?.cached;
    final currentEntry = entry;
    if (currentEntry != null) {
      final state =
          lookup?.state ??
          classifyVocabularyEntryState(
            entry: currentEntry,
            cached: cached,
            contentVersion: contentVersion,
          );
      if (state.isValid) {
        _applyCached(cached!);
        _notify();
        await _probeConfig();
        return;
      }
      // 失效生词：不自动请求，只探测方案以启用「重新生成」。
      await _probeConfig();
      if (_disposed) return;
      _setStale(state.staleLabel!);
      return;
    }
    if (cached != null && cached.contentVersion == contentVersion) {
      _applyCached(cached);
      _notify();
      // 只为判断能否重新生成而探测方案，不发起请求，也不影响缓存展示。
      await _probeConfig();
      return;
    }

    final active = await _loadActiveForRequest();
    if (_disposed || active == null) return;
    await _beginStream(active);
  }

  /// 重试当前请求：不重新查缓存，直接向模型发起新请求。
  Future<void> retry() async {
    if (_disposed) return;
    await _cancelStream();
    _completed = false;
    reasoningText = '';
    reasoningDuration = null;
    reasoningExpanded = true;
    partial = null;
    explanation = null;
    _previousExplanation = null;
    _content = '';
    final active = await _loadActiveForRequest();
    if (_disposed || active == null) return;
    await _beginStream(active);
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
    final store = explanationStore;
    if (store == null) return;
    final key = _entryKey;

    starBusy = true;
    _notify();
    try {
      if (isStarred) {
        // stale 生词没有完整释义，仍可按条目键移出生词本。
        await store.removeVocabulary(key);
        if (_disposed) return;
        isStarred = false;
      } else {
        final explanation = this.explanation;
        if (explanation == null) return;
        final now = DateTime.now().millisecondsSinceEpoch;
        await store.addVocabulary(
          VocabularyEntry(
            id: newId(),
            passageKey: key.passageKey,
            sentenceKey: key.sentenceKey,
            paragraphKey: query.paragraphKey,
            selectedText: query.selectedText,
            normalizedText: key.normalizedText,
            startOffset: query.startOffset,
            endOffset: query.endOffset,
            status: VocabularyStatus.learning,
            contentVersion: contentVersion,
            createdAt: now,
            updatedAt: now,
          ),
        );
        if (_disposed) return;
        isStarred = true;
      }
    } catch (error) {
      debugPrint('更新生词失败：$error');
    } finally {
      if (!_disposed) {
        starBusy = false;
        _notify();
      }
    }
  }

  Future<ExplanationLookup?> _loadLookup() async {
    final store = explanationStore;
    if (store == null) return null;
    try {
      return await store.load(
        _entryKey,
        contentVersion: contentVersion,
        entry: entry,
      );
    } catch (error) {
      debugPrint('读取释义存储失败，按无缓存处理：$error');
      return null;
    }
  }

  Future<void> _refreshStarState() async {
    final store = explanationStore;
    if (store == null) {
      isStarred = false;
      return;
    }
    try {
      final lookup = await store.load(
        _entryKey,
        contentVersion: contentVersion,
        entry: entry,
      );
      if (_disposed) return;
      isStarred = lookup.vocabularyEntry != null;
    } catch (error) {
      debugPrint('读取生词状态失败：$error');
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

  /// 读取并记录当前方案；失败时直接进入 unconfigured/error。
  Future<ActiveAiConfig?> _loadActiveForRequest() async {
    final resolution = await aiRequest.resolveConfig();
    if (_disposed) return null;
    switch (resolution) {
      case AiConfigReady(:final active):
        _active = active;
        hasUsableConfig = true;
        return active;
      case AiConfigMissing():
        _active = null;
        hasUsableConfig = false;
        _setUnconfigured();
        return null;
      case AiConfigSecureStorageUnavailable():
        _active = null;
        hasUsableConfig = false;
        _setUnconfigured(resolution.failureMessage);
        return null;
      case AiConfigLoadFailed():
        _active = null;
        hasUsableConfig = false;
        _setError(resolution.failureMessage!);
        return null;
    }
  }

  Future<void> _probeConfig() async {
    final resolution = await aiRequest.resolveConfig();
    if (_disposed) return;
    switch (resolution) {
      case AiConfigReady(:final active):
        _active = active;
        hasUsableConfig = true;
      case AiConfigMissing():
        _active = null;
        hasUsableConfig = false;
      case AiConfigSecureStorageUnavailable() || AiConfigLoadFailed():
        _active = null;
        hasUsableConfig = false;
        debugPrint('读取 API 方案失败：${resolution.failureMessage}');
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
    _reasoningStopwatch
      ..reset()
      ..start();
    _notify();

    _request = aiRequest.start(
      active: active,
      request: AiExplanationRequest(
        query: query.selectedText,
        sentence: query.sentenceText,
        paragraph: query.paragraphText,
        sentenceTranslation: query.sentenceTranslation,
      ),
      listener: AiRequestListener(
        onEvent: _onEvent,
        onError: _onStreamError,
        onDone: _onStreamDone,
      ),
    );
  }

  void _onEvent(AiStreamEvent event) {
    if (_disposed) return;
    switch (event) {
      case AiReasoningDelta(:final text):
        if (text.isEmpty) return;
        reasoningText += text;
        _notify();
      case AiContentDelta(:final text):
        if (text.isEmpty) return;
        _content += text;
        final parsed = partial = parseExplanationPartial(
          _content,
          fallbackLemma: _fallbackLemma,
        );
        // 首个非元数据正文出现时才折叠推理，耗时从请求开始计。
        if (reasoningDuration == null && _hasBodyContent(parsed)) {
          _reasoningStopwatch.stop();
          reasoningDuration = _reasoningStopwatch.elapsed;
          reasoningExpanded = false;
        }
        _notify();
      case AiStreamCompleted():
        unawaited(_complete(event));
    }
  }

  bool _hasBodyContent(ParsedExplanation? parsed) {
    if (parsed == null) return false;
    return parsed.contextMeaning.trim().isNotEmpty ||
        (parsed.morphology?.trim().isNotEmpty ?? false) ||
        (parsed.usage?.trim().isNotEmpty ?? false);
  }

  Future<void> _complete(AiStreamCompleted event) async {
    if (_disposed || _completed) return;
    _completed = true;
    final content = event.content.isNotEmpty ? event.content : _content;
    final reasoning = event.reasoning.isNotEmpty
        ? event.reasoning
        : reasoningText;
    reasoningText = reasoning;
    reasoningDuration ??= event.reasoningDuration;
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
    final key = _entryKey;
    final result = Explanation(
      id: newId(),
      passageKey: key.passageKey,
      sentenceKey: key.sentenceKey,
      paragraphKey: query.paragraphKey,
      selectedText: query.selectedText,
      normalizedText: key.normalizedText,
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

    final store = explanationStore;
    var saved = result;
    if (store != null) {
      VocabularyEntry? updatedEntry;
      final currentEntry = entry;
      if (currentEntry != null) {
        final normalized = query.normalizedText.trim();
        if (normalized.isNotEmpty &&
            normalized != currentEntry.normalizedText) {
          debugPrint(
            '生词重新生成的查询词与条目键不一致，保留原条目键：'
            '${currentEntry.normalizedText} != $normalized',
          );
        }
        updatedEntry = currentEntry.copyWith(
          startOffset: query.startOffset,
          endOffset: query.endOffset,
          contentVersion: contentVersion,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        );
      }
      try {
        saved = await store.saveGenerated(result, entry: updatedEntry);
      } catch (error) {
        if (_disposed) return;
        _setError('无法写入释义缓存：$error');
        return;
      }
    }
    if (_disposed) return;

    _previousExplanation = null;
    partial = parsed;
    explanation = saved;
    phase = ExplanationPhase.completed;
    statusLabel = '实时生成';
    isStreaming = false;
    _cancelRequest();
    await _refreshStarState();
    if (_disposed) return;
    _notify();
  }

  void _onStreamError(String message) {
    if (_disposed) return;
    _setError(message);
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
    _cancelRequest();
    _notify();
  }

  void _cancelRequest() {
    final request = _request;
    _request = null;
    if (request != null) unawaited(request.cancel());
  }

  Future<void> _cancelStream() async {
    final request = _request;
    _request = null;
    if (request != null) await request.cancel();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelRequest();
    super.dispose();
  }
}
