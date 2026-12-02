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
  Stream<List<AiConfig>> watchConfigs();

  Future<List<AiConfig>> listConfigs();

  Stream<AiConfig?> watchActiveConfig();

  Future<AiConfig?> getActiveConfig();

  Future<ActiveAiConfig?> loadActive();

  Future<AiConfig> saveConfig(AiConfigInput input);

  Future<void> deleteConfig(String id);

  Future<void> setActiveConfig(String id);

  Future<String?> readApiKey(String configId);
}

abstract interface class ExplanationCacheRepository {
  Future<Explanation?> find({
    required String passageKey,
    required String sentenceKey,
    required String normalizedText,
  });

  Stream<List<Explanation>> watchAll();

  Future<List<Explanation>> listAll();

  Future<void> save(Explanation explanation);
}

abstract interface class VocabularyRepository {
  Stream<List<VocabularyEntry>> watchAll();

  Future<List<VocabularyEntry>> listAll();

  Future<VocabularyEntry?> find({
    required String passageKey,
    required String sentenceKey,
    required String normalizedText,
  });

  Future<void> save(VocabularyEntry entry);

  Future<void> remove({
    required String passageKey,
    required String sentenceKey,
    required String normalizedText,
  });

  Future<void> setStatus({
    required String passageKey,
    required String sentenceKey,
    required String normalizedText,
    required VocabularyStatus status,
  });
}
