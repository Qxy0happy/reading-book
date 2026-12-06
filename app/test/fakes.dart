import 'dart:async';

import 'package:readingbook/ai/ai_gateway.dart';
import 'package:readingbook/ai/ai_protocol.dart';
import 'package:readingbook/data/ai/secret_store.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/domain/repositories.dart';

class FakeContentRepository implements ContentRepository {
  FakeContentRepository(this.content);

  final PassageContent content;

  @override
  Future<List<Paper>> listPapers() async => [
    Paper(year: content.passage.year, code: 'english1'),
  ];

  @override
  Future<List<PassageSummary>> listPassages() async => [
    PassageSummary(
      key: content.passage.key,
      year: content.passage.year,
      part: content.passage.part,
      textNo: content.passage.textNo,
      titleZh: content.passage.titleZh,
      titleEn: content.passage.titleEn,
      wordCount: content.passage.wordCount,
      partBType: content.passage.partBType,
      displayOrder: content.passage.displayOrder,
    ),
  ];

  @override
  Future<PassageContent> loadPassage(String passageKey) async => content;

  @override
  Future<String> readContentVersion() async => 'test';
}

class FakeProgressRepository implements ProgressRepository {
  final List<ReadingProgress> progress = [];
  final List<Bookmark> bookmarks = [];
  ReaderSettings settings = ReaderSettings.defaults;

  final StreamController<List<ReadingProgress>> _progressController =
      StreamController<List<ReadingProgress>>.broadcast();
  final StreamController<List<Bookmark>> _bookmarkController =
      StreamController<List<Bookmark>>.broadcast();
  final StreamController<ReaderSettings> _settingsController =
      StreamController<ReaderSettings>.broadcast();

  @override
  Stream<ReadingProgress?> watchProgress(String passageKey) async* {
    yield _progressFor(passageKey);
    yield* _progressController.stream.map((_) => _progressFor(passageKey));
  }

  @override
  Stream<List<ReadingProgress>> watchAllProgress() async* {
    yield List.unmodifiable(progress);
    yield* _progressController.stream;
  }

  @override
  Stream<List<Bookmark>> watchBookmarks() async* {
    yield List.unmodifiable(bookmarks);
    yield* _bookmarkController.stream;
  }

  @override
  Stream<ReaderSettings> watchSettings() async* {
    yield settings;
    yield* _settingsController.stream;
  }

  @override
  Future<void> saveProgress(ReadingProgress value) async {
    progress.removeWhere((item) => item.passageKey == value.passageKey);
    progress.add(value);
    _progressController.add(List.unmodifiable(progress));
  }

  @override
  Future<void> setRead(String passageKey, bool isRead) async {
    final existing = _progressFor(passageKey);
    await saveProgress(
      existing?.copyWith(isRead: isRead) ??
          ReadingProgress(
            passageKey: passageKey,
            lastParagraphKey: null,
            lastSentenceKey: null,
            isRead: isRead,
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
    );
  }

  @override
  Future<void> addBookmark(String passageKey, String paragraphKey) async {
    if (bookmarks.any((bookmark) => bookmark.paragraphKey == paragraphKey)) {
      return;
    }
    bookmarks.add(
      Bookmark(
        passageKey: passageKey,
        paragraphKey: paragraphKey,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    _bookmarkController.add(List.unmodifiable(bookmarks));
  }

  @override
  Future<void> removeBookmark(String paragraphKey) async {
    bookmarks.removeWhere((bookmark) => bookmark.paragraphKey == paragraphKey);
    _bookmarkController.add(List.unmodifiable(bookmarks));
  }

  @override
  Future<void> saveSettings(ReaderSettings value) async {
    settings = value;
    _settingsController.add(value);
  }

  ReadingProgress? _progressFor(String passageKey) {
    for (final item in progress) {
      if (item.passageKey == passageKey) return item;
    }
    return null;
  }

  Future<void> dispose() async {
    await _progressController.close();
    await _bookmarkController.close();
    await _settingsController.close();
  }
}

class InMemorySecretStore implements SecretStore {
  InMemorySecretStore({
    Map<String, String>? initial,
    this.failWrites = false,
    this.failReads = false,
    this.failDeletes = false,
    this.corruptWrites = false,
  }) : values = {...?initial};

  final Map<String, String> values;
  bool failWrites;
  bool failReads;
  bool failDeletes;
  bool corruptWrites;

  @override
  Future<void> write(String key, String value) async {
    if (failWrites) {
      throw const SecretStoreException('无法访问系统安全存储');
    }
    values[key] = corruptWrites ? 'corrupted-$value' : value;
  }

  @override
  Future<String?> read(String key) async {
    if (failReads) {
      throw const SecretStoreException('无法访问系统安全存储');
    }
    return values[key];
  }

  @override
  Future<void> delete(String key) async {
    if (failDeletes) {
      throw const SecretStoreException('无法访问系统安全存储');
    }
    values.remove(key);
  }
}

class FakeAiConfigRepository implements AiConfigRepository {
  FakeAiConfigRepository({this.active, this.loadError, List<AiConfig>? configs})
    : configs = [...?configs];

  ActiveAiConfig? active;
  Object? loadError;
  final List<AiConfig> configs;

  @override
  Future<ActiveAiConfig?> loadActive() async {
    if (loadError != null) throw loadError!;
    return active;
  }

  @override
  Future<AiConfig?> getActiveConfig() async => active?.config;

  @override
  Future<List<AiConfig>> listConfigs() async => List.unmodifiable(configs);

  @override
  Future<String?> readApiKey(String configId) async =>
      active?.config.id == configId ? active?.apiKey : null;

  @override
  Future<AiConfig> saveConfig(AiConfigInput input) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final saved = AiConfig(
      id: input.id ?? 'fake-${configs.length + 1}',
      name: input.name,
      baseUrl: input.baseUrl,
      model: input.model,
      thinkingEffort: input.thinkingEffort,
      isActive: configs.isEmpty,
      createdAt: now,
      updatedAt: now,
    );
    configs
      ..removeWhere((config) => config.id == saved.id)
      ..add(saved);
    return saved;
  }

  @override
  Future<void> deleteConfig(String id) async {
    configs.removeWhere((config) => config.id == id);
    if (active?.config.id == id) active = null;
  }

  @override
  Future<void> setActiveConfig(String id) async {
    final index = configs.indexWhere((config) => config.id == id);
    if (index < 0) return;
    for (var cursor = 0; cursor < configs.length; cursor++) {
      configs[cursor] = configs[cursor].copyWith(isActive: cursor == index);
    }
  }
}

class FakeExplanationCacheRepository implements ExplanationCacheRepository {
  final List<Explanation> entries = [];
  final StreamController<List<Explanation>> _controller =
      StreamController<List<Explanation>>.broadcast();
  int saveCount = 0;

  @override
  Future<Explanation?> find(ExplanationKey key) async {
    for (final entry in entries) {
      if (ExplanationKey.fromExplanation(entry) == key) return entry;
    }
    return null;
  }

  @override
  Stream<List<Explanation>> watchAll() async* {
    yield List.unmodifiable(entries);
    yield* _controller.stream;
  }

  @override
  Future<List<Explanation>> listAll() async => List.unmodifiable(entries);

  @override
  Future<void> save(Explanation explanation) async {
    saveCount++;
    final index = entries.indexWhere(
      (entry) =>
          entry.passageKey == explanation.passageKey &&
          entry.sentenceKey == explanation.sentenceKey &&
          entry.normalizedText == explanation.normalizedText,
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    if (index >= 0) {
      final existing = entries[index];
      entries[index] = explanation.copyWith(
        id: existing.id,
        createdAt: existing.createdAt,
        updatedAt: now,
      );
    } else {
      entries.add(explanation.copyWith(updatedAt: now));
    }
    _controller.add(List.unmodifiable(entries));
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}

class FakeGatewayRequest {
  const FakeGatewayRequest({
    required this.baseUrl,
    required this.apiKey,
    required this.model,
    required this.thinkingEffort,
    required this.query,
    required this.sentence,
    required this.paragraph,
    required this.sentenceTranslation,
  });

  final String baseUrl;
  final String apiKey;
  final String model;
  final ThinkingEffort thinkingEffort;
  final String query;
  final String sentence;
  final String paragraph;
  final String? sentenceTranslation;
}

class FakeAiGateway extends AiGateway {
  FakeAiGateway();

  AiException? error;
  bool cancelled = false;
  final List<FakeGatewayRequest> requests = [];
  final List<StreamController<AiStreamEvent>> streams = [];

  StreamController<AiStreamEvent> get lastStream => streams.last;

  @override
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
    requests.add(
      FakeGatewayRequest(
        baseUrl: baseUrl,
        apiKey: apiKey,
        model: model,
        thinkingEffort: thinkingEffort,
        query: query,
        sentence: sentence,
        paragraph: paragraph,
        sentenceTranslation: sentenceTranslation,
      ),
    );
    final failure = error;
    if (failure != null) {
      return Stream<AiStreamEvent>.error(failure);
    }
    final controller = StreamController<AiStreamEvent>(
      onCancel: () {
        cancelled = true;
      },
    );
    streams.add(controller);
    return controller.stream;
  }

  final List<List<Map<String, String>>> chatRequests = [];

  @override
  Stream<AiStreamEvent> streamChat({
    required String baseUrl,
    required String apiKey,
    required String model,
    required ThinkingEffort thinkingEffort,
    required List<Map<String, String>> messages,
    int? maxTokens,
  }) {
    chatRequests.add(messages);
    final failure = error;
    if (failure != null) {
      return Stream<AiStreamEvent>.error(failure);
    }
    final controller = StreamController<AiStreamEvent>(
      onCancel: () {
        cancelled = true;
      },
    );
    streams.add(controller);
    return controller.stream;
  }
}

class FakeQuestionChatRepository implements QuestionChatRepository {
  final List<QuestionChatMessage> messages = [];
  final StreamController<List<QuestionChatMessage>> _controller =
      StreamController.broadcast();

  List<QuestionChatMessage> _for(String passageKey, int questionNumber) =>
      messages
          .where(
            (message) =>
                message.passageKey == passageKey &&
                message.questionNumber == questionNumber,
          )
          .toList(growable: false);

  @override
  Stream<List<QuestionChatMessage>> watchMessages(
    String passageKey,
    int questionNumber,
  ) async* {
    yield _for(passageKey, questionNumber);
    yield* _controller.stream.map((_) => _for(passageKey, questionNumber));
  }

  @override
  Future<void> append(QuestionChatMessage message) async {
    messages.add(message);
    _controller.add(List.unmodifiable(messages));
  }

  @override
  Future<void> clear(String passageKey, int questionNumber) async {
    messages.removeWhere(
      (message) =>
          message.passageKey == passageKey &&
          message.questionNumber == questionNumber,
    );
    _controller.add(List.unmodifiable(messages));
  }

  @override
  Future<Set<int>> questionNumbersWithMessages(String passageKey) async =>
      messages
          .where((message) => message.passageKey == passageKey)
          .map((message) => message.questionNumber)
          .toSet();

  Future<void> dispose() async {
    await _controller.close();
  }
}

class FakeVocabularyRepository implements VocabularyRepository {
  final List<VocabularyEntry> entries = [];
  final StreamController<List<VocabularyEntry>> _controller =
      StreamController<List<VocabularyEntry>>.broadcast();

  int saveCount = 0;
  int removeCount = 0;
  int statusCount = 0;
  Future<void>? saveGate;

  @override
  Future<VocabularyEntry?> find(ExplanationKey key) async {
    for (final entry in entries) {
      if (ExplanationKey.fromVocabularyEntry(entry) == key) return entry;
    }
    return null;
  }

  @override
  Stream<List<VocabularyEntry>> watchAll() async* {
    yield List.unmodifiable(entries);
    yield* _controller.stream;
  }

  @override
  Future<List<VocabularyEntry>> listAll() async => List.unmodifiable(entries);

  @override
  Future<void> save(VocabularyEntry entry) async {
    saveCount++;
    final gate = saveGate;
    if (gate != null) await gate;
    final index = entries.indexWhere(
      (item) =>
          item.passageKey == entry.passageKey &&
          item.sentenceKey == entry.sentenceKey &&
          item.normalizedText == entry.normalizedText,
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    if (index >= 0) {
      final existing = entries[index];
      entries[index] = entry.copyWith(
        id: existing.id,
        createdAt: existing.createdAt,
        updatedAt: now,
      );
    } else {
      entries.add(entry.copyWith(updatedAt: now));
    }
    _emit();
  }

  @override
  Future<void> remove(ExplanationKey key) async {
    removeCount++;
    entries.removeWhere(
      (entry) => ExplanationKey.fromVocabularyEntry(entry) == key,
    );
    _emit();
  }

  @override
  Future<void> setStatus({
    required ExplanationKey key,
    required VocabularyStatus status,
  }) async {
    statusCount++;
    final index = entries.indexWhere(
      (entry) => ExplanationKey.fromVocabularyEntry(entry) == key,
    );
    if (index < 0) return;
    entries[index] = entries[index].copyWith(
      status: status,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    _emit();
  }

  void _emit() => _controller.add(List.unmodifiable(entries));

  Future<void> dispose() async {
    await _controller.close();
  }
}
