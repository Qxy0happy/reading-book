import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/data/ai/explanation_store.dart';
import 'package:readingbook/data/progress/progress_database.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/vocabulary/vocabulary_entry_state.dart';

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

const _key = ExplanationKey(
  passageKey: '2024-A-T1',
  sentenceKey: '2024-A-T1-P01-S01',
  normalizedText: 'accounted for',
);

void main() {
  late ProgressDatabase db;
  late DriftExplanationStore store;

  setUp(() {
    db = ProgressDatabase(NativeDatabase.memory());
    store = DriftExplanationStore(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('saveGenerated 保存后 load 按唯一键保留全部字段', () async {
    final saved = _explanation();
    final returned = await store.saveGenerated(saved);

    expect(returned.id, 'cache-1');
    final lookup = await store.load(_key, contentVersion: '2024-v1');
    final found = lookup.cached;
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
    expect(lookup.vocabularyEntry, isNull);
    expect(lookup.state, isNull);
  });

  test('同唯一键 saveGenerated 更新内容并保留 id 与 createdAt', () async {
    await store.saveGenerated(_explanation(createdAt: 111));
    final first = (await store.load(_key, contentVersion: '2024-v1')).cached!;

    await store.saveGenerated(
      _explanation(
        id: 'incoming-id',
        contextMeaning: '重新生成的释义。',
        modelName: 'deepseek-reasoner',
        thinkingEffort: ThinkingEffort.high,
        contentVersion: '2024-v2',
        createdAt: 999,
      ),
    );

    final updated = (await store.load(_key, contentVersion: '2024-v2')).cached!;
    expect(updated.id, first.id);
    expect(updated.createdAt, first.createdAt);
    expect(updated.updatedAt, greaterThanOrEqualTo(first.updatedAt));
    expect(updated.contextMeaning, '重新生成的释义。');
    expect(updated.modelName, 'deepseek-reasoner');
    expect(updated.thinkingEffort, ThinkingEffort.high);
    expect(updated.contentVersion, '2024-v2');
  });

  test('saveGenerated 带 entry 时一起更新缓存与生词偏移和版本', () async {
    await store.addVocabulary(_entry(createdAt: 111));
    final updatedEntry = _entry(
      startOffset: 4,
      endOffset: 17,
      contentVersion: '2024-v2',
    );

    await store.saveGenerated(
      _explanation(contentVersion: '2024-v2', contextMeaning: '新释义。'),
      entry: updatedEntry,
    );

    final lookup = await store.load(
      _key,
      contentVersion: '2024-v2',
      entry: updatedEntry,
    );
    expect(lookup.cached?.contextMeaning, '新释义。');
    expect(lookup.vocabularyEntry, isNotNull);
    expect(lookup.vocabularyEntry!.id, 'vocab-1');
    expect(lookup.vocabularyEntry!.createdAt, 111);
    expect(lookup.vocabularyEntry!.startOffset, 4);
    expect(lookup.vocabularyEntry!.endOffset, 17);
    expect(lookup.vocabularyEntry!.contentVersion, '2024-v2');
    expect(lookup.state, VocabularyEntryState.valid);
  });

  test('不同标准化查询词各自成行', () async {
    await store.saveGenerated(_explanation());
    await store.saveGenerated(
      _explanation(
        id: 'cache-2',
        selectedText: 'Account',
        normalizedText: 'account',
      ),
    );

    final second = await store.load(
      const ExplanationKey(
        passageKey: '2024-A-T1',
        sentenceKey: '2024-A-T1-P01-S01',
        normalizedText: 'account',
      ),
      contentVersion: '2024-v1',
    );
    expect(second.cached?.normalizedText, 'account');
  });

  test('addVocabulary、removeVocabulary 与 setVocabularyStatus', () async {
    await store.addVocabulary(_entry(updatedAt: 1));
    await store.addVocabulary(
      _entry(
        id: 'vocab-2',
        selectedText: 'Account',
        normalizedText: 'account',
        startOffset: 0,
        endOffset: 7,
      ),
    );

    final first = await store.load(_key, contentVersion: '2024-v1');
    expect(first.vocabularyEntry?.id, 'vocab-1');

    await store.setVocabularyStatus(
      entry: _entry(),
      status: VocabularyStatus.mastered,
    );
    final mastered = (await store.load(
      _key,
      contentVersion: '2024-v1',
    )).vocabularyEntry!;
    expect(mastered.status, VocabularyStatus.mastered);
    expect(mastered.updatedAt, greaterThan(1));

    await store.removeVocabulary(_key);
    final remaining = await store.watchVocabulary().first;
    expect(remaining, hasLength(1));
    expect(remaining.single.normalizedText, 'account');
  });

  test('watchVocabularyItems 关联缓存并给出失效状态与展示字段', () async {
    await store.addVocabulary(_entry(id: 'missing', createdAt: 1));
    await store.addVocabulary(
      _entry(
        id: 'outdated',
        selectedText: 'delay',
        normalizedText: 'delay',
        contentVersion: 'old',
        createdAt: 2,
      ),
    );
    await store.addVocabulary(
      _entry(
        id: 'valid',
        selectedText: 'account',
        normalizedText: 'account',
        createdAt: 3,
      ),
    );
    await store.saveGenerated(
      _explanation(
        id: 'cache-delay',
        selectedText: 'delay',
        normalizedText: 'delay',
        contextMeaning: '旧释义。',
        contentVersion: 'old',
      ),
    );
    await store.saveGenerated(
      _explanation(
        id: 'cache-account',
        selectedText: 'account',
        normalizedText: 'account',
        lemma: 'account',
        contextMeaning: ' 新释义。 ',
        contentVersion: '2024-v1',
      ),
    );

    final items = await store
        .watchVocabularyItems(contentVersion: '2024-v1')
        .first;
    final byId = {for (final item in items) item.entry.id: item};

    expect(byId['missing']!.cached, isNull);
    expect(byId['missing']!.state, VocabularyEntryState.cacheMissing);
    expect(byId['missing']!.staleLabel, '缓存已失效');
    expect(byId['missing']!.lemma, 'Accounted for');

    expect(byId['outdated']!.state, VocabularyEntryState.contentUpdated);
    expect(byId['outdated']!.staleLabel, '内容已更新');

    expect(byId['valid']!.state, VocabularyEntryState.valid);
    expect(byId['valid']!.staleLabel, isNull);
    expect(byId['valid']!.lemma, 'account');
    expect(byId['valid']!.contextMeaning, '新释义。');
  });

  test('同一数据库文件重新打开后缓存与生词仍在', () async {
    final directory = await Directory.systemTemp.createTemp(
      'readingbook_store_',
    );
    final file = File('${directory.path}/progress.sqlite');
    try {
      final firstDb = ProgressDatabase(NativeDatabase(file));
      await DriftExplanationStore(firstDb)
          .saveGenerated(_explanation(), entry: _entry());
      await firstDb.close();

      final secondDb = ProgressDatabase(NativeDatabase(file));
      try {
        final lookup = await DriftExplanationStore(secondDb)
            .load(_key, contentVersion: '2024-v1', entry: _entry());
        expect(lookup.cached?.contextMeaning, '本句中表示解释、说明。');
        expect(lookup.vocabularyEntry?.selectedText, 'Accounted for');
        expect(lookup.vocabularyEntry?.status, VocabularyStatus.learning);
        expect(lookup.state, VocabularyEntryState.valid);
      } finally {
        await secondDb.close();
      }
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
