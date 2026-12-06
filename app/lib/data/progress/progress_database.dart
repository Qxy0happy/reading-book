import 'package:drift/drift.dart';

part 'progress_database.g.dart';

@DataClassName('BookmarkRow')
class BookmarkTable extends Table {
  @override
  String get tableName => 'bookmark';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get passageKey => text()();
  TextColumn get paragraphKey => text()();
  IntColumn get createdAt => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {paragraphKey},
  ];
}

@DataClassName('ReadingProgressRow')
class ReadingProgressTable extends Table {
  @override
  String get tableName => 'reading_progress';

  TextColumn get passageKey => text()();
  TextColumn get lastParagraphKey => text().nullable()();
  TextColumn get lastSentenceKey => text().nullable()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {passageKey};
}

@DataClassName('SettingsRow')
class SettingsTable extends Table {
  @override
  String get tableName => 'settings';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DataClassName('AiConfigRow')
class AiConfigTable extends Table {
  @override
  String get tableName => 'ai_config';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get baseUrl => text()();
  TextColumn get model => text()();
  TextColumn get thinkingEffort =>
      text().withDefault(const Constant('default'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('ExplanationCacheRow')
class ExplanationCacheTable extends Table {
  @override
  String get tableName => 'explanation_cache';

  TextColumn get id => text()();
  TextColumn get passageKey => text()();
  TextColumn get sentenceKey => text()();
  TextColumn get paragraphKey => text()();
  TextColumn get selectedText => text()();
  TextColumn get normalizedText => text()();
  TextColumn get lemma => text()();
  TextColumn get contextMeaning => text()();
  TextColumn get morphology => text().nullable()();
  TextColumn get usage => text().nullable()();
  TextColumn get reasoning => text().nullable()();
  IntColumn get reasoningMs => integer().nullable()();
  TextColumn get modelName => text()();
  TextColumn get thinkingEffort => text()();
  TextColumn get contentVersion => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {passageKey, sentenceKey, normalizedText},
  ];
}

@DataClassName('VocabularyEntryRow')
class VocabularyEntryTable extends Table {
  @override
  String get tableName => 'vocabulary_entry';

  TextColumn get id => text()();
  TextColumn get passageKey => text()();
  TextColumn get sentenceKey => text()();
  TextColumn get paragraphKey => text()();
  TextColumn get selectedText => text()();
  TextColumn get normalizedText => text()();
  IntColumn get startOffset => integer()();
  IntColumn get endOffset => integer()();
  TextColumn get status => text()();
  TextColumn get contentVersion => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {passageKey, sentenceKey, normalizedText},
  ];
}

@DataClassName('QuestionChatMessageRow')
class QuestionChatMessageTable extends Table {
  @override
  String get tableName => 'question_chat_message';

  TextColumn get id => text()();
  TextColumn get passageKey => text()();
  IntColumn get questionNumber => integer()();
  TextColumn get role => text()();
  TextColumn get content => text()();
  TextColumn get modelName => text().nullable()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    BookmarkTable,
    ReadingProgressTable,
    SettingsTable,
    AiConfigTable,
    ExplanationCacheTable,
    VocabularyEntryTable,
    QuestionChatMessageTable,
  ],
)
class ProgressDatabase extends _$ProgressDatabase {
  ProgressDatabase(super.e);

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.createTable(aiConfigTable);
        await migrator.createTable(explanationCacheTable);
        await migrator.createTable(vocabularyEntryTable);
      }
      if (from < 3) {
        await migrator.createTable(questionChatMessageTable);
      }
    },
  );
}
