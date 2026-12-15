import 'dart:async';

import 'package:readingbook/ai/ai_gateway.dart';
import 'package:readingbook/ai/ai_protocol.dart';
import 'package:readingbook/data/ai/secret_store.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/domain/repositories.dart';
import 'package:readingbook/vocabulary/vocabulary_entry_state.dart';

import 'method_fixtures.dart';

class FakeContentRepository implements ContentRepository {
  FakeContentRepository(
    this.content, {
    List<MethodModule>? methodModules,
    Map<String, MethodModuleDetail>? methodDetails,
  }) : methodModules = methodModules ?? methodModulesFixture(),
       methodDetails = methodDetails ?? methodDetailsFixture();

  final PassageContent content;
  final List<MethodModule> methodModules;
  final Map<String, MethodModuleDetail> methodDetails;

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

  @override
  Future<List<MethodModule>> listMethodModules() async => methodModules;

  @override
  Future<MethodModuleDetail> loadMethodModule(String moduleKey) async {
    final detail = methodDetails[moduleKey];
    if (detail == null) {
      throw StateError('method module not found: $moduleKey');
    }
    return detail;
  }

  @override
  Future<DecisionWizard> loadDecisionWizard(String moduleKey) async =>
      (await loadMethodModule(moduleKey)).wizard;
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

class FakeExplanationStore implements ExplanationStore {
  final List<Explanation> caches = [];
  final List<VocabularyEntry> entries = [];
  final StreamController<void> _changes = StreamController<void>.broadcast();

  int cacheSaveCount = 0;
  int vocabularySaveCount = 0;
  int removeCount = 0;
  int statusCount = 0;
  Future<void>? vocabularySaveGate;

  @override
  Future<ExplanationLookup> load(
    ExplanationKey key, {
    required String contentVersion,
    VocabularyEntry? entry,
  }) async {
    final cached = _findCache(key);
    final savedEntry = _findEntry(key);
    final state = entry == null
        ? null
        : classifyVocabularyEntryState(
            entry: entry,
            cached: cached,
            contentVersion: contentVersion,
          );
    return ExplanationLookup(
      cached: cached,
      vocabularyEntry: savedEntry,
      state: state,
    );
  }

  @override
  Future<Explanation> saveGenerated(
    Explanation explanation, {
    VocabularyEntry? entry,
  }) async {
    cacheSaveCount++;
    final key = ExplanationKey.fromExplanation(explanation);
    final index = caches.indexWhere(
      (item) => ExplanationKey.fromExplanation(item) == key,
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    final saved = index >= 0
        ? explanation.copyWith(
            id: caches[index].id,
            createdAt: caches[index].createdAt,
            updatedAt: now,
          )
        : explanation.copyWith(updatedAt: now);
    if (index >= 0) {
      caches[index] = saved;
    } else {
      caches.add(saved);
    }
    if (entry != null) {
      await _saveEntry(entry);
    }
    _emit();
    return saved;
  }

  @override
  Future<void> addVocabulary(VocabularyEntry entry) async {
    await _saveEntry(entry);
    _emit();
  }

  @override
  Future<void> removeVocabulary(ExplanationKey key) async {
    removeCount++;
    entries.removeWhere(
      (entry) => ExplanationKey.fromVocabularyEntry(entry) == key,
    );
    _emit();
  }

  @override
  Future<void> setVocabularyStatus({
    required VocabularyEntry entry,
    required VocabularyStatus status,
  }) async {
    statusCount++;
    final index = entries.indexWhere(
      (item) =>
          ExplanationKey.fromVocabularyEntry(item) ==
          ExplanationKey.fromVocabularyEntry(entry),
    );
    if (index < 0) return;
    entries[index] = entries[index].copyWith(
      status: status,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    _emit();
  }

  @override
  Stream<List<VocabularyEntry>> watchVocabulary() async* {
    yield List.unmodifiable(entries);
    yield* _changes.stream.map((_) => List.unmodifiable(entries));
  }

  @override
  Stream<List<VocabularyItem>> watchVocabularyItems({
    required String contentVersion,
  }) async* {
    yield _items(contentVersion);
    yield* _changes.stream.map((_) => _items(contentVersion));
  }

  Future<void> _saveEntry(VocabularyEntry entry) async {
    vocabularySaveCount++;
    final gate = vocabularySaveGate;
    if (gate != null) await gate;
    final key = ExplanationKey.fromVocabularyEntry(entry);
    final index = entries.indexWhere(
      (item) => ExplanationKey.fromVocabularyEntry(item) == key,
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
  }

  List<VocabularyItem> _items(String contentVersion) => [
    for (final entry in entries) _itemFor(entry, contentVersion),
  ];

  VocabularyItem _itemFor(VocabularyEntry entry, String contentVersion) {
    final cached = _findCache(ExplanationKey.fromVocabularyEntry(entry));
    return VocabularyItem(
      entry: entry,
      cached: cached,
      state: classifyVocabularyEntryState(
        entry: entry,
        cached: cached,
        contentVersion: contentVersion,
      ),
    );
  }

  Explanation? _findCache(ExplanationKey key) {
    for (final cache in caches) {
      if (ExplanationKey.fromExplanation(cache) == key) return cache;
    }
    return null;
  }

  VocabularyEntry? _findEntry(ExplanationKey key) {
    for (final entry in entries) {
      if (ExplanationKey.fromVocabularyEntry(entry) == key) return entry;
    }
    return null;
  }

  void _emit() {
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<void> dispose() async {
    await _changes.close();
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
  final List<int?> chatMaxTokens = [];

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
    chatMaxTokens.add(maxTokens);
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
