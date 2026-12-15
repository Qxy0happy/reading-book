import 'package:flutter/foundation.dart';

String? _meaningfulTitle(String? value) {
  final title = value?.trim();
  if (title == null || title.isEmpty || title == '.' || title == '。') {
    return null;
  }
  return title;
}

enum ReaderTheme { paper, dark, eyeCare }

extension ReaderThemeWire on ReaderTheme {
  String get wireName => switch (this) {
    ReaderTheme.paper => 'paper',
    ReaderTheme.dark => 'dark',
    ReaderTheme.eyeCare => 'eye_care',
  };

  static ReaderTheme fromWire(String? value) => switch (value) {
    'dark' => ReaderTheme.dark,
    'eye_care' => ReaderTheme.eyeCare,
    _ => ReaderTheme.paper,
  };
}

@immutable
class Paper {
  const Paper({required this.year, required this.code, this.title});

  final int year;
  final String code;
  final String? title;
}

@immutable
class PassageSummary {
  const PassageSummary({
    required this.key,
    required this.year,
    required this.part,
    required this.textNo,
    required this.titleZh,
    required this.titleEn,
    required this.wordCount,
    required this.partBType,
    required this.displayOrder,
  });

  final String key;
  final int year;
  final String part;
  final int? textNo;
  final String? titleZh;
  final String? titleEn;
  final int wordCount;
  final String? partBType;
  final int displayOrder;

  String get label {
    if (part == 'A' && textNo != null) return 'Part A · Text $textNo';
    return 'Part $part';
  }

  bool get hasTitle =>
      _meaningfulTitle(titleZh) != null || _meaningfulTitle(titleEn) != null;

  String get displayTitle =>
      _meaningfulTitle(titleZh) ?? _meaningfulTitle(titleEn) ?? label;
}

@immutable
class Passage {
  const Passage({
    required this.key,
    required this.year,
    required this.part,
    required this.textNo,
    required this.titleZh,
    required this.titleEn,
    required this.sourceNote,
    required this.wordCount,
    required this.partBType,
    required this.displayOrder,
  });

  final String key;
  final int year;
  final String part;
  final int? textNo;
  final String? titleZh;
  final String? titleEn;
  final String? sourceNote;
  final int wordCount;
  final String? partBType;
  final int displayOrder;

  String get label {
    if (part == 'A' && textNo != null) return 'Part A · Text $textNo';
    return 'Part $part';
  }

  bool get hasTitle =>
      _meaningfulTitle(titleZh) != null || _meaningfulTitle(titleEn) != null;

  String get displayTitle =>
      _meaningfulTitle(titleZh) ?? _meaningfulTitle(titleEn) ?? label;
}

@immutable
class Paragraph {
  const Paragraph({
    required this.key,
    required this.ordinal,
    required this.label,
    required this.headingEn,
    required this.headingZh,
    required this.speaker,
    required this.textEn,
    required this.textZh,
    required this.translationSource,
    required this.translationStatus,
  });

  final String key;
  final int ordinal;
  final String? label;
  final String? headingEn;
  final String? headingZh;
  final String? speaker;
  final String textEn;
  final String? textZh;
  final String? translationSource;
  final String translationStatus;

  bool get hasTranslation => textZh != null && textZh!.isNotEmpty;
  bool get isMachine => translationStatus == 'machine';
}

@immutable
class Sentence {
  const Sentence({
    required this.key,
    required this.ordinal,
    required this.textEn,
    required this.textZh,
    required this.examNo,
  });

  final String key;
  final int ordinal;
  final String textEn;
  final String? textZh;
  final int? examNo;
}

@immutable
class Gap {
  const Gap({
    required this.gapNo,
    required this.afterParagraphOrdinal,
    required this.afterSentenceOrdinal,
  });

  final int gapNo;
  final int afterParagraphOrdinal;
  final int? afterSentenceOrdinal;
}

@immutable
class PartBOption {
  const PartBOption({
    required this.optionKey,
    required this.ordinal,
    required this.textEn,
    required this.textZh,
  });

  final String optionKey;
  final int ordinal;
  final String textEn;
  final String? textZh;
}

@immutable
class QuestionOption {
  const QuestionOption({
    required this.key,
    required this.ordinal,
    required this.textEn,
  });

  final String key;
  final int ordinal;
  final String textEn;
}

@immutable
class Question {
  const Question({
    required this.number,
    required this.stemEn,
    required this.options,
    required this.answerKey,
    required this.explanation,
    required this.explanationSource,
  });

  final int number;
  final String stemEn;
  final List<QuestionOption> options;
  final String answerKey;
  final String? explanation;
  final String? explanationSource;

  bool get hasExplanation => explanation?.trim().isNotEmpty ?? false;
}

enum QuestionChatRole { user, assistant }

extension QuestionChatRoleWire on QuestionChatRole {
  String get wireName => name;

  static QuestionChatRole fromWire(String value) =>
      value == 'assistant' ? QuestionChatRole.assistant : QuestionChatRole.user;
}

@immutable
class QuestionChatMessage {
  const QuestionChatMessage({
    required this.id,
    required this.passageKey,
    required this.questionNumber,
    required this.role,
    required this.content,
    required this.modelName,
    required this.createdAt,
  });

  final String id;
  final String passageKey;
  final int questionNumber;
  final QuestionChatRole role;
  final String content;
  final String? modelName;
  final int createdAt;

  bool get isUser => role == QuestionChatRole.user;
}

@immutable
class PassageContent {
  const PassageContent({
    required this.passage,
    required this.paragraphs,
    required this.sentencesByParagraph,
    required this.gaps,
    required this.options,
    this.questions = const [],
  });

  final Passage passage;
  final List<Paragraph> paragraphs;
  final Map<String, List<Sentence>> sentencesByParagraph;
  final List<Gap> gaps;
  final List<PartBOption> options;
  final List<Question> questions;

  List<Sentence> sentencesFor(String paragraphKey) =>
      sentencesByParagraph[paragraphKey] ?? const [];
}

@immutable
class Bookmark {
  const Bookmark({
    required this.passageKey,
    required this.paragraphKey,
    required this.createdAt,
  });

  final String passageKey;
  final String paragraphKey;
  final int createdAt;
}

@immutable
class ReadingProgress {
  const ReadingProgress({
    required this.passageKey,
    required this.lastParagraphKey,
    required this.lastSentenceKey,
    required this.isRead,
    required this.updatedAt,
  });

  final String passageKey;
  final String? lastParagraphKey;
  final String? lastSentenceKey;
  final bool isRead;
  final int updatedAt;

  ReadingProgress copyWith({
    String? lastParagraphKey,
    String? lastSentenceKey,
    bool? isRead,
    int? updatedAt,
  }) => ReadingProgress(
    passageKey: passageKey,
    lastParagraphKey: lastParagraphKey ?? this.lastParagraphKey,
    lastSentenceKey: lastSentenceKey ?? this.lastSentenceKey,
    isRead: isRead ?? this.isRead,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

@immutable
class ReaderSettings {
  const ReaderSettings({
    required this.fontSize,
    required this.lineHeight,
    required this.theme,
    required this.showTranslations,
    required this.librarySort,
  });

  static const defaults = ReaderSettings(
    fontSize: 18,
    lineHeight: 1.7,
    theme: ReaderTheme.paper,
    showTranslations: false,
    librarySort: 'year_asc',
  );

  final double fontSize;
  final double lineHeight;
  final ReaderTheme theme;
  final bool showTranslations;
  final String librarySort;

  ReaderSettings copyWith({
    double? fontSize,
    double? lineHeight,
    ReaderTheme? theme,
    bool? showTranslations,
    String? librarySort,
  }) => ReaderSettings(
    fontSize: fontSize ?? this.fontSize,
    lineHeight: lineHeight ?? this.lineHeight,
    theme: theme ?? this.theme,
    showTranslations: showTranslations ?? this.showTranslations,
    librarySort: librarySort ?? this.librarySort,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReaderSettings &&
          other.fontSize == fontSize &&
          other.lineHeight == lineHeight &&
          other.theme == theme &&
          other.showTranslations == showTranslations &&
          other.librarySort == librarySort;

  @override
  int get hashCode =>
      Object.hash(fontSize, lineHeight, theme, showTranslations, librarySort);

  Map<String, String> toMap() => {
    'font_size': fontSize.toString(),
    'line_height': lineHeight.toString(),
    'theme': theme.wireName,
    'show_translations': showTranslations ? '1' : '0',
    'library_sort': librarySort,
  };

  factory ReaderSettings.fromMap(Map<String, String> map) => ReaderSettings(
    fontSize: double.tryParse(map['font_size'] ?? '') ?? defaults.fontSize,
    lineHeight:
        double.tryParse(map['line_height'] ?? '') ?? defaults.lineHeight,
    theme: ReaderThemeWire.fromWire(map['theme']),
    showTranslations: map['show_translations'] == '1',
    librarySort: map['library_sort'] ?? defaults.librarySort,
  );
}

enum ThinkingEffort { defaultEffort, low, medium, high }

extension ThinkingEffortWire on ThinkingEffort {
  String get wireName => switch (this) {
    ThinkingEffort.defaultEffort => 'default',
    ThinkingEffort.low => 'low',
    ThinkingEffort.medium => 'medium',
    ThinkingEffort.high => 'high',
  };

  String? get reasoningEffort => switch (this) {
    ThinkingEffort.defaultEffort => null,
    ThinkingEffort.low => 'low',
    ThinkingEffort.medium => 'medium',
    ThinkingEffort.high => 'high',
  };

  static ThinkingEffort fromWire(String? value) => switch (value) {
    'low' => ThinkingEffort.low,
    'medium' => ThinkingEffort.medium,
    'high' => ThinkingEffort.high,
    _ => ThinkingEffort.defaultEffort,
  };
}

@immutable
class AiConfig {
  const AiConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.model,
    required this.thinkingEffort,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String baseUrl;
  final String model;
  final ThinkingEffort thinkingEffort;
  final bool isActive;
  final int createdAt;
  final int updatedAt;

  String get host => Uri.tryParse(baseUrl)?.host ?? baseUrl;

  AiConfig copyWith({
    String? id,
    String? name,
    String? baseUrl,
    String? model,
    ThinkingEffort? thinkingEffort,
    bool? isActive,
    int? createdAt,
    int? updatedAt,
  }) => AiConfig(
    id: id ?? this.id,
    name: name ?? this.name,
    baseUrl: baseUrl ?? this.baseUrl,
    model: model ?? this.model,
    thinkingEffort: thinkingEffort ?? this.thinkingEffort,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

@immutable
class AiConfigInput {
  const AiConfigInput({
    this.id,
    required this.name,
    required this.baseUrl,
    required this.model,
    this.thinkingEffort = ThinkingEffort.defaultEffort,
    this.apiKey,
  });

  final String? id;
  final String name;
  final String baseUrl;
  final String model;
  final ThinkingEffort thinkingEffort;
  final String? apiKey;
}

@immutable
class ActiveAiConfig {
  const ActiveAiConfig({required this.config, required this.apiKey});

  final AiConfig config;
  final String apiKey;
}

enum VocabularyStatus { learning, mastered }

extension VocabularyStatusWire on VocabularyStatus {
  String get wireName => switch (this) {
    VocabularyStatus.learning => 'learning',
    VocabularyStatus.mastered => 'mastered',
  };

  static VocabularyStatus fromWire(String? value) => switch (value) {
    'mastered' => VocabularyStatus.mastered,
    _ => VocabularyStatus.learning,
  };
}

/// 释义缓存与生词共用的唯一键：篇目、句、标准化查询词。
@immutable
class ExplanationKey {
  const ExplanationKey({
    required this.passageKey,
    required this.sentenceKey,
    required this.normalizedText,
  });

  factory ExplanationKey.fromExplanation(Explanation explanation) =>
      ExplanationKey(
        passageKey: explanation.passageKey,
        sentenceKey: explanation.sentenceKey,
        normalizedText: explanation.normalizedText,
      );

  factory ExplanationKey.fromVocabularyEntry(VocabularyEntry entry) =>
      ExplanationKey(
        passageKey: entry.passageKey,
        sentenceKey: entry.sentenceKey,
        normalizedText: entry.normalizedText,
      );

  final String passageKey;
  final String sentenceKey;
  final String normalizedText;

  /// 用于 map 索引与调试输出的稳定字符串。
  String get storageKey => '$passageKey\u0000$sentenceKey\u0000$normalizedText';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExplanationKey &&
          other.passageKey == passageKey &&
          other.sentenceKey == sentenceKey &&
          other.normalizedText == normalizedText;

  @override
  int get hashCode => Object.hash(passageKey, sentenceKey, normalizedText);

  @override
  String toString() => 'ExplanationKey($storageKey)';
}

@immutable
class Explanation {
  const Explanation({
    required this.id,
    required this.passageKey,
    required this.sentenceKey,
    required this.paragraphKey,
    required this.selectedText,
    required this.normalizedText,
    required this.lemma,
    required this.contextMeaning,
    this.morphology,
    this.usage,
    this.reasoning,
    this.reasoningMs,
    required this.modelName,
    required this.thinkingEffort,
    required this.contentVersion,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String passageKey;
  final String sentenceKey;
  final String paragraphKey;
  final String selectedText;
  final String normalizedText;
  final String lemma;
  final String contextMeaning;
  final String? morphology;
  final String? usage;
  final String? reasoning;
  final int? reasoningMs;
  final String modelName;
  final ThinkingEffort thinkingEffort;
  final String contentVersion;
  final int createdAt;
  final int updatedAt;

  bool get hasMorphology => morphology?.trim().isNotEmpty ?? false;
  bool get hasUsage => usage?.trim().isNotEmpty ?? false;
  bool get hasReasoning => reasoning?.trim().isNotEmpty ?? false;

  Explanation copyWith({
    String? id,
    String? passageKey,
    String? sentenceKey,
    String? paragraphKey,
    String? selectedText,
    String? normalizedText,
    String? lemma,
    String? contextMeaning,
    String? morphology,
    String? usage,
    String? reasoning,
    int? reasoningMs,
    String? modelName,
    ThinkingEffort? thinkingEffort,
    String? contentVersion,
    int? createdAt,
    int? updatedAt,
  }) => Explanation(
    id: id ?? this.id,
    passageKey: passageKey ?? this.passageKey,
    sentenceKey: sentenceKey ?? this.sentenceKey,
    paragraphKey: paragraphKey ?? this.paragraphKey,
    selectedText: selectedText ?? this.selectedText,
    normalizedText: normalizedText ?? this.normalizedText,
    lemma: lemma ?? this.lemma,
    contextMeaning: contextMeaning ?? this.contextMeaning,
    morphology: morphology ?? this.morphology,
    usage: usage ?? this.usage,
    reasoning: reasoning ?? this.reasoning,
    reasoningMs: reasoningMs ?? this.reasoningMs,
    modelName: modelName ?? this.modelName,
    thinkingEffort: thinkingEffort ?? this.thinkingEffort,
    contentVersion: contentVersion ?? this.contentVersion,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

@immutable
class VocabularyEntry {
  const VocabularyEntry({
    required this.id,
    required this.passageKey,
    required this.sentenceKey,
    required this.paragraphKey,
    required this.selectedText,
    required this.normalizedText,
    required this.startOffset,
    required this.endOffset,
    required this.status,
    required this.contentVersion,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String passageKey;
  final String sentenceKey;
  final String paragraphKey;
  final String selectedText;
  final String normalizedText;
  final int startOffset;
  final int endOffset;
  final VocabularyStatus status;
  final String contentVersion;
  final int createdAt;
  final int updatedAt;

  VocabularyEntry copyWith({
    String? id,
    String? passageKey,
    String? sentenceKey,
    String? paragraphKey,
    String? selectedText,
    String? normalizedText,
    int? startOffset,
    int? endOffset,
    VocabularyStatus? status,
    String? contentVersion,
    int? createdAt,
    int? updatedAt,
  }) => VocabularyEntry(
    id: id ?? this.id,
    passageKey: passageKey ?? this.passageKey,
    sentenceKey: sentenceKey ?? this.sentenceKey,
    paragraphKey: paragraphKey ?? this.paragraphKey,
    selectedText: selectedText ?? this.selectedText,
    normalizedText: normalizedText ?? this.normalizedText,
    startOffset: startOffset ?? this.startOffset,
    endOffset: endOffset ?? this.endOffset,
    status: status ?? this.status,
    contentVersion: contentVersion ?? this.contentVersion,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

@immutable
class MethodModule {
  const MethodModule({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.tagline,
    required this.author,
    required this.sourceNote,
    required this.sourceList,
    required this.scopeNote,
    required this.displayOrder,
  });

  final String key;
  final String title;
  final String subtitle;
  final String tagline;
  final String author;
  final String sourceNote;
  final String sourceList;
  final String scopeNote;
  final int displayOrder;
}

enum MethodDocumentKind { core, chapter, cheatsheet, glossary, patterns }

extension MethodDocumentKindWire on MethodDocumentKind {
  String get wireName => switch (this) {
    MethodDocumentKind.core => 'core',
    MethodDocumentKind.chapter => 'chapter',
    MethodDocumentKind.cheatsheet => 'cheatsheet',
    MethodDocumentKind.glossary => 'glossary',
    MethodDocumentKind.patterns => 'patterns',
  };
}

MethodDocumentKind methodDocumentKindFromWire(String value) => switch (value) {
  'core' => MethodDocumentKind.core,
  'chapter' => MethodDocumentKind.chapter,
  'cheatsheet' => MethodDocumentKind.cheatsheet,
  'glossary' => MethodDocumentKind.glossary,
  'patterns' => MethodDocumentKind.patterns,
  _ => throw StateError('unknown method document kind: $value'),
};

@immutable
class MethodDocument {
  const MethodDocument({
    required this.kind,
    required this.key,
    required this.title,
    required this.summary,
    required this.ordinal,
    required this.markdown,
  });

  final MethodDocumentKind kind;
  final String key;
  final String title;
  final String summary;
  final int ordinal;
  final String markdown;
}

@immutable
class WizardOption {
  const WizardOption({
    required this.ordinal,
    required this.label,
    required this.resultTitle,
    required this.resultBody,
  });

  final int ordinal;
  final String label;
  final String resultTitle;
  final String resultBody;
}

@immutable
class DecisionWizard {
  const DecisionWizard({required this.prompt, required this.options});

  final String prompt;
  final List<WizardOption> options;
}

@immutable
class MethodModuleDetail {
  const MethodModuleDetail({
    required this.module,
    required this.core,
    required this.chapters,
    required this.cheatsheet,
    required this.glossary,
    required this.patterns,
    required this.wizard,
  });

  final MethodModule module;
  final MethodDocument core;
  final List<MethodDocument> chapters;
  final MethodDocument cheatsheet;
  final MethodDocument glossary;
  final MethodDocument patterns;
  final DecisionWizard wizard;
}
