import 'package:flutter/foundation.dart';

import '../vocabulary/vocabulary_entry_state.dart';
import 'models.dart';

abstract interface class ContentRepository {
  Future<List<Paper>> listPapers();

  Future<List<PassageSummary>> listPassages();

  Future<PassageContent> loadPassage(String passageKey);

  Future<String> readContentVersion();

  Future<List<MethodModule>> listMethodModules();

  Future<MethodModuleDetail> loadMethodModule(String moduleKey);

  Future<DecisionWizard> loadDecisionWizard(String moduleKey);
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

@immutable
class ExplanationLookup {
  const ExplanationLookup({
    required this.cached,
    required this.vocabularyEntry,
    required this.state,
  });

  final Explanation? cached;
  final VocabularyEntry? vocabularyEntry;
  final VocabularyEntryState? state;

  bool get isStarred => vocabularyEntry != null;
}

@immutable
class VocabularyItem {
  const VocabularyItem({
    required this.entry,
    required this.cached,
    required this.state,
  });

  final VocabularyEntry entry;
  final Explanation? cached;
  final VocabularyEntryState state;

  String get lemma {
    final value = cached?.lemma.trim() ?? '';
    return value.isEmpty ? entry.selectedText : cached!.lemma;
  }

  String get contextMeaning => cached?.contextMeaning.trim() ?? '';

  String? get staleLabel => state.staleLabel;
}

abstract interface class ExplanationStore {
  Future<ExplanationLookup> load(
    ExplanationKey key, {
    required String contentVersion,
    VocabularyEntry? entry,
  });

  Future<Explanation> saveGenerated(
    Explanation explanation, {
    VocabularyEntry? entry,
  });

  Future<void> addVocabulary(VocabularyEntry entry);

  Future<void> removeVocabulary(ExplanationKey key);

  Future<void> setVocabularyStatus({
    required VocabularyEntry entry,
    required VocabularyStatus status,
  });

  Stream<List<VocabularyEntry>> watchVocabulary();

  Stream<List<VocabularyItem>> watchVocabularyItems({
    required String contentVersion,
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
