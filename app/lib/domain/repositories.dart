import 'models.dart';

abstract interface class ContentRepository {
  Future<List<Paper>> listPapers();

  Future<List<PassageSummary>> listPassages();

  Future<PassageContent> loadPassage(String passageKey);

  Future<String> readContentVersion();
}

abstract interface class ProgressRepository {
  Stream<ReadingProgress?> watchProgress(String passageKey);

  Stream<List<ReadingProgress>> watchAllProgress();

  Stream<List<Bookmark>> watchBookmarks();

  Stream<ReaderSettings> watchSettings();

  Future<void> saveProgress(ReadingProgress progress);

  Future<void> setRead(String passageKey, bool isRead);

  Future<void> addBookmark(String passageKey, String paragraphKey);

  Future<void> removeBookmark(String paragraphKey);

  Future<void> saveSettings(ReaderSettings settings);
}

abstract interface class AiConfigRepository {
  Future<List<AiConfig>> listConfigs();

  Future<AiConfig?> getActiveConfig();

  Future<ActiveAiConfig?> loadActive();

  Future<AiConfig> saveConfig(AiConfigInput input);

  Future<void> deleteConfig(String id);

  Future<void> setActiveConfig(String id);

  Future<String?> readApiKey(String configId);
}

abstract interface class ExplanationCacheRepository {
  Future<Explanation?> find(ExplanationKey key);

  Stream<List<Explanation>> watchAll();

  Future<List<Explanation>> listAll();

  Future<void> save(Explanation explanation);
}

abstract interface class VocabularyRepository {
  Stream<List<VocabularyEntry>> watchAll();

  Future<List<VocabularyEntry>> listAll();

  Future<VocabularyEntry?> find(ExplanationKey key);

  Future<void> save(VocabularyEntry entry);

  Future<void> remove(ExplanationKey key);

  Future<void> setStatus({
    required ExplanationKey key,
    required VocabularyStatus status,
  });
}

abstract interface class QuestionChatRepository {
  Stream<List<QuestionChatMessage>> watchMessages(
    String passageKey,
    int questionNumber,
  );

  Future<void> append(QuestionChatMessage message);

  Future<void> clear(String passageKey, int questionNumber);

  Future<Set<int>> questionNumbersWithMessages(String passageKey);
}
