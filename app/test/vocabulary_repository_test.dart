import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/data/ai/vocabulary_repository_impl.dart';
import 'package:readingbook/data/progress/progress_database.dart';
import 'package:readingbook/domain/models.dart';

VocabularyEntry _entry({
  String id = 'vocab-1',
  String passageKey = '2024-A-T1',
  String sentenceKey = '2024-A-T1-P01-S01',
  String paragraphKey = '2024-A-T1-P01',
  String selectedText = 'Accounted for',
  String normalizedText = 'accounted for',
  int startOffset = 0,
  int endOffset = 13,
  VocabularyStatus status = VocabularyStatus.learning,
  String contentVersion = '2024-v1',
  int createdAt = 100,
  int updatedAt = 100,
}) => VocabularyEntry(
  id: id,
  passageKey: passageKey,
  sentenceKey: sentenceKey,
  paragraphKey: paragraphKey,
  selectedText: selectedText,
  normalizedText: normalizedText,
  startOffset: startOffset,
  endOffset: endOffset,
  status: status,
  contentVersion: contentVersion,
  createdAt: createdAt,
  updatedAt: updatedAt,
);

void main() {
  late ProgressDatabase db;
  late DriftVocabularyRepository repository;

  setUp(() {
    db = ProgressDatabase(NativeDatabase.memory());
    repository = DriftVocabularyRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('保存后按唯一键查找并保留全部字段', () async {
    final saved = _entry();
    await repository.save(saved);

    final found = await repository.find(
      ExplanationKey.fromVocabularyEntry(saved),
    );
    expect(found, isNotNull);
    expect(found!.id, 'vocab-1');
    expect(found.passageKey, saved.passageKey);
    expect(found.sentenceKey, saved.sentenceKey);
    expect(found.paragraphKey, saved.paragraphKey);
    expect(found.selectedText, saved.selectedText);
    expect(found.normalizedText, saved.normalizedText);
    expect(found.startOffset, saved.startOffset);
    expect(found.endOffset, saved.endOffset);
    expect(found.status, VocabularyStatus.learning);
    expect(found.contentVersion, saved.contentVersion);
    expect(found.createdAt, saved.createdAt);

    expect(await repository.listAll(), hasLength(1));
    expect(await repository.watchAll().first, hasLength(1));
  });

  test('同唯一键保存更新内容并保留 id 与 createdAt', () async {
    await repository.save(_entry(createdAt: 111));
    final first = (await repository.listAll()).single;

    await repository.save(
      _entry(
        id: 'incoming-id',
        selectedText: 'accounted',
        startOffset: 0,
        endOffset: 9,
        contentVersion: '2024-v2',
        createdAt: 999,
      ),
    );

    final rows = await repository.listAll();
    expect(rows, hasLength(1));
    final updated = rows.single;
    expect(updated.id, first.id);
    expect(updated.createdAt, first.createdAt);
    expect(updated.updatedAt, greaterThanOrEqualTo(first.updatedAt));
    expect(updated.selectedText, 'accounted');
    expect(updated.endOffset, 9);
    expect(updated.contentVersion, '2024-v2');
  });

  test('remove 只删除匹配唯一键的条目', () async {
    await repository.save(_entry());
    await repository.save(
      _entry(
        id: 'vocab-2',
        selectedText: 'Account',
        normalizedText: 'account',
        startOffset: 0,
        endOffset: 7,
      ),
    );

    await repository.remove(
      const ExplanationKey(
        passageKey: '2024-A-T1',
        sentenceKey: '2024-A-T1-P01-S01',
        normalizedText: 'accounted for',
      ),
    );

    final rows = await repository.listAll();
    expect(rows, hasLength(1));
    expect(rows.single.normalizedText, 'account');
  });

  test('setStatus 切换学习状态并刷新 updatedAt', () async {
    await repository.save(_entry(updatedAt: 1));

    await repository.setStatus(
      key: const ExplanationKey(
        passageKey: '2024-A-T1',
        sentenceKey: '2024-A-T1-P01-S01',
        normalizedText: 'accounted for',
      ),
      status: VocabularyStatus.mastered,
    );

    final mastered = (await repository.listAll()).single;
    expect(mastered.status, VocabularyStatus.mastered);
    expect(mastered.updatedAt, greaterThan(1));

    await repository.setStatus(
      key: const ExplanationKey(
        passageKey: '2024-A-T1',
        sentenceKey: '2024-A-T1-P01-S01',
        normalizedText: 'accounted for',
      ),
      status: VocabularyStatus.learning,
    );
    expect(
      (await repository.listAll()).single.status,
      VocabularyStatus.learning,
    );
  });

  test('不同标准化查询词各自成行', () async {
    await repository.save(_entry());
    await repository.save(
      _entry(
        id: 'vocab-2',
        selectedText: 'accounted',
        normalizedText: 'accounted',
        startOffset: 0,
        endOffset: 9,
      ),
    );

    expect(await repository.listAll(), hasLength(2));
  });

  test('同一数据库文件重新打开后生词仍在', () async {
    final directory = await Directory.systemTemp.createTemp(
      'readingbook_vocabulary_',
    );
    final file = File('${directory.path}/progress.sqlite');
    try {
      final firstDb = ProgressDatabase(NativeDatabase(file));
      await DriftVocabularyRepository(firstDb).save(_entry());
      await firstDb.close();

      final secondDb = ProgressDatabase(NativeDatabase(file));
      try {
        final found = await DriftVocabularyRepository(secondDb).find(
          const ExplanationKey(
            passageKey: '2024-A-T1',
            sentenceKey: '2024-A-T1-P01-S01',
            normalizedText: 'accounted for',
          ),
        );
        expect(found, isNotNull);
        expect(found!.selectedText, 'Accounted for');
        expect(found.status, VocabularyStatus.learning);
      } finally {
        await secondDb.close();
      }
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
