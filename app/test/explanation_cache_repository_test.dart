import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/data/ai/explanation_cache_repository_impl.dart';
import 'package:readingbook/data/progress/progress_database.dart';
import 'package:readingbook/domain/models.dart';

Explanation _explanation({
  String id = 'cache-1',
  String passageKey = '2024-A-T1',
  String sentenceKey = '2024-A-T1-P01-S01',
  String paragraphKey = '2024-A-T1-P01',
  String selectedText = 'Accounted for',
  String normalizedText = 'accounted for',
  String lemma = 'account for',
  String contextMeaning = '本句中表示解释、说明。',
  String? morphology = 'account + for',
  String? usage = 'account for the delay',
  String? reasoning = '先理解句子。',
  int? reasoningMs = 3200,
  String modelName = 'deepseek-chat',
  ThinkingEffort thinkingEffort = ThinkingEffort.low,
  String contentVersion = '2024-v1',
  int createdAt = 100,
  int updatedAt = 100,
}) => Explanation(
  id: id,
  passageKey: passageKey,
  sentenceKey: sentenceKey,
  paragraphKey: paragraphKey,
  selectedText: selectedText,
  normalizedText: normalizedText,
  lemma: lemma,
  contextMeaning: contextMeaning,
  morphology: morphology,
  usage: usage,
  reasoning: reasoning,
  reasoningMs: reasoningMs,
  modelName: modelName,
  thinkingEffort: thinkingEffort,
  contentVersion: contentVersion,
  createdAt: createdAt,
  updatedAt: updatedAt,
);

void main() {
  late ProgressDatabase db;
  late DriftExplanationCacheRepository repository;

  setUp(() {
    db = ProgressDatabase(NativeDatabase.memory());
    repository = DriftExplanationCacheRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('保存后按唯一键查找并保留全部字段', () async {
    final saved = _explanation();
    await repository.save(saved);

    final found = await repository.find(
      passageKey: saved.passageKey,
      sentenceKey: saved.sentenceKey,
      normalizedText: saved.normalizedText,
    );
    expect(found, isNotNull);
    expect(found!.id, 'cache-1');
    expect(found.passageKey, saved.passageKey);
    expect(found.sentenceKey, saved.sentenceKey);
    expect(found.paragraphKey, saved.paragraphKey);
    expect(found.selectedText, saved.selectedText);
    expect(found.normalizedText, saved.normalizedText);
    expect(found.lemma, saved.lemma);
    expect(found.contextMeaning, saved.contextMeaning);
    expect(found.morphology, saved.morphology);
    expect(found.usage, saved.usage);
    expect(found.reasoning, saved.reasoning);
    expect(found.reasoningMs, saved.reasoningMs);
    expect(found.modelName, saved.modelName);
    expect(found.thinkingEffort, saved.thinkingEffort);
    expect(found.contentVersion, saved.contentVersion);
    expect(found.createdAt, saved.createdAt);

    expect(await repository.listAll(), hasLength(1));
    expect(await repository.watchAll().first, hasLength(1));
  });

  test('同唯一键保存更新内容并保留 id 与 createdAt', () async {
    await repository.save(_explanation(createdAt: 111));
    final first = (await repository.listAll()).single;

    await repository.save(
      _explanation(
        id: 'incoming-id',
        contextMeaning: '重新生成的释义。',
        modelName: 'deepseek-reasoner',
        thinkingEffort: ThinkingEffort.high,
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
    expect(updated.contextMeaning, '重新生成的释义。');
    expect(updated.modelName, 'deepseek-reasoner');
    expect(updated.thinkingEffort, ThinkingEffort.high);
    expect(updated.contentVersion, '2024-v2');
  });

  test('不同标准化查询词各自成行', () async {
    await repository.save(_explanation());
    await repository.save(
      _explanation(
        id: 'cache-2',
        selectedText: 'Account',
        normalizedText: 'account',
      ),
    );

    expect(await repository.listAll(), hasLength(2));
  });

  test('同一数据库文件重新打开后缓存仍在', () async {
    final directory = await Directory.systemTemp.createTemp(
      'readingbook_cache_',
    );
    final file = File('${directory.path}/progress.sqlite');
    try {
      final firstDb = ProgressDatabase(NativeDatabase(file));
      final firstRepository = DriftExplanationCacheRepository(firstDb);
      await firstRepository.save(_explanation());
      await firstDb.close();

      final secondDb = ProgressDatabase(NativeDatabase(file));
      try {
        final secondRepository = DriftExplanationCacheRepository(secondDb);
        final found = await secondRepository.find(
          passageKey: '2024-A-T1',
          sentenceKey: '2024-A-T1-P01-S01',
          normalizedText: 'accounted for',
        );
        expect(found, isNotNull);
        expect(found!.contextMeaning, '本句中表示解释、说明。');
      } finally {
        await secondDb.close();
      }
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
