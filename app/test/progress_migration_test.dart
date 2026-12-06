import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/data/ai/ai_config_repository_impl.dart';
import 'package:readingbook/data/progress/progress_database.dart';
import 'package:readingbook/data/progress/progress_repository_impl.dart';
import 'package:readingbook/domain/models.dart';
import 'package:sqlite3/sqlite3.dart';

import 'fakes.dart';

Future<Set<String>> _columns(ProgressDatabase db, String table) async {
  final rows = await db.customSelect('PRAGMA table_info($table)').get();
  return rows.map((row) => row.data['name'] as String).toSet();
}

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('readingbook_migrate_');
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  test('v1 进度库升级到 v3 保留书签、进度与设置', () async {
    final file = File('${directory.path}/progress.sqlite');
    final raw = sqlite3.open(file.path);
    raw.execute('''
      CREATE TABLE bookmark (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        passage_key TEXT NOT NULL,
        paragraph_key TEXT NOT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE UNIQUE INDEX bookmark_paragraph_key ON bookmark (paragraph_key);
      CREATE TABLE reading_progress (
        passage_key TEXT NOT NULL PRIMARY KEY,
        last_paragraph_key TEXT,
        last_sentence_key TEXT,
        is_read INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE settings (
        key TEXT NOT NULL PRIMARY KEY,
        value TEXT NOT NULL
      );
      INSERT INTO bookmark (passage_key, paragraph_key, created_at)
        VALUES ('2024-A-T1', '2024-A-T1-P03', 11);
      INSERT INTO reading_progress
        (passage_key, last_paragraph_key, last_sentence_key, is_read, updated_at)
        VALUES ('2024-A-T1', '2024-A-T1-P03', '2024-A-T1-P03-S01', 1, 22);
      INSERT INTO settings (key, value) VALUES
        ('font_size', '22'),
        ('line_height', '1.9'),
        ('theme', 'dark'),
        ('show_translations', '1'),
        ('library_sort', 'year_desc');
      PRAGMA user_version = 1;
    ''');
    raw.close();

    final db = ProgressDatabase(NativeDatabase(file));
    try {
      final repository = DriftProgressRepository(db);

      final bookmarks = await repository.watchBookmarks().first;
      expect(bookmarks, hasLength(1));
      expect(bookmarks.single.passageKey, '2024-A-T1');
      expect(bookmarks.single.paragraphKey, '2024-A-T1-P03');
      expect(bookmarks.single.createdAt, 11);

      final progress = await repository.watchProgress('2024-A-T1').first;
      expect(progress?.lastParagraphKey, '2024-A-T1-P03');
      expect(progress?.lastSentenceKey, '2024-A-T1-P03-S01');
      expect(progress?.isRead, isTrue);
      expect(progress?.updatedAt, 22);

      final settings = await repository.watchSettings().first;
      expect(settings.fontSize, 22);
      expect(settings.lineHeight, 1.9);
      expect(settings.theme, ReaderTheme.dark);
      expect(settings.showTranslations, isTrue);
      expect(settings.librarySort, 'year_desc');

      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.data['user_version'], 3);

      expect(await _columns(db, 'ai_config'), {
        'id',
        'name',
        'base_url',
        'model',
        'thinking_effort',
        'is_active',
        'created_at',
        'updated_at',
      });
      expect(await _columns(db, 'explanation_cache'), {
        'id',
        'passage_key',
        'sentence_key',
        'paragraph_key',
        'selected_text',
        'normalized_text',
        'lemma',
        'context_meaning',
        'morphology',
        'usage',
        'reasoning',
        'reasoning_ms',
        'model_name',
        'thinking_effort',
        'content_version',
        'created_at',
        'updated_at',
      });
      expect(await _columns(db, 'vocabulary_entry'), {
        'id',
        'passage_key',
        'sentence_key',
        'paragraph_key',
        'selected_text',
        'normalized_text',
        'start_offset',
        'end_offset',
        'status',
        'content_version',
        'created_at',
        'updated_at',
      });
      expect(await _columns(db, 'question_chat_message'), {
        'id',
        'passage_key',
        'question_number',
        'role',
        'content',
        'model_name',
        'created_at',
      });

      Future<void> insertExplanation(String id) => db.customStatement(
        'INSERT INTO explanation_cache ('
        'id, passage_key, sentence_key, paragraph_key, selected_text, '
        'normalized_text, lemma, context_meaning, model_name, '
        'thinking_effort, content_version, created_at, updated_at'
        ") VALUES ('$id', 'p', 's', 'par', 'Text', 'text', 'text', "
        "'释义', 'model', 'default', 'v1', 1, 1)",
      );
      await insertExplanation('e1');
      await expectLater(
        insertExplanation('e2'),
        throwsA(
          predicate(
            (error) => '$error'.contains('UNIQUE constraint failed'),
            '唯一键冲突',
          ),
        ),
      );

      Future<void> insertVocabulary(String id) => db.customStatement(
        'INSERT INTO vocabulary_entry ('
        'id, passage_key, sentence_key, paragraph_key, selected_text, '
        'normalized_text, start_offset, end_offset, status, '
        'content_version, created_at, updated_at'
        ") VALUES ('$id', 'p', 's', 'par', 'Text', 'text', 0, 4, "
        "'learning', 'v1', 1, 1)",
      );
      await insertVocabulary('v1');
      await expectLater(
        insertVocabulary('v2'),
        throwsA(
          predicate(
            (error) => '$error'.contains('UNIQUE constraint failed'),
            '唯一键冲突',
          ),
        ),
      );

      final aiRepository = DriftAiConfigRepository(db, InMemorySecretStore());
      final saved = await aiRepository.saveConfig(
        const AiConfigInput(
          name: 'DeepSeek',
          baseUrl: 'https://api.deepseek.com',
          model: 'deepseek-chat',
          apiKey: 'sk-migrated',
        ),
      );
      expect(saved.isActive, isTrue);
      expect(await aiRepository.listConfigs(), hasLength(1));
    } finally {
      await db.close();
    }
  });
}
