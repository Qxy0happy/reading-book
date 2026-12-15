import 'dart:async';

import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../../domain/repositories.dart';
import '../../vocabulary/vocabulary_entry_state.dart';
import '../progress/progress_database.dart';

class DriftExplanationStore implements ExplanationStore {
  DriftExplanationStore(this._db);

  final ProgressDatabase _db;

  @override
  Future<ExplanationLookup> load(
    ExplanationKey key, {
    required String contentVersion,
    VocabularyEntry? entry,
  }) async {
    final cachedRow = await _cacheByKey(key).getSingleOrNull();
    final cached = cachedRow == null ? null : _mapCache(cachedRow);
    final entryRow = await _vocabularyByKey(key).getSingleOrNull();
    final savedEntry = entryRow == null ? null : _mapVocabulary(entryRow);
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
    late Explanation saved;
    await _db.transaction(() async {
      saved = await _saveCacheRow(explanation);
      if (entry != null) {
        await _saveVocabularyRow(entry);
      }
    });
    return saved;
  }

  @override
  Future<void> addVocabulary(VocabularyEntry entry) async {
    await _db.transaction(() async {
      await _saveVocabularyRow(entry);
    });
  }

  @override
  Future<void> removeVocabulary(ExplanationKey key) async {
    await (_db.delete(_db.vocabularyEntryTable)..where(
          (table) =>
              table.passageKey.equals(key.passageKey) &
              table.sentenceKey.equals(key.sentenceKey) &
              table.normalizedText.equals(key.normalizedText),
        ))
        .go();
  }

  @override
  Future<void> setVocabularyStatus({
    required VocabularyEntry entry,
    required VocabularyStatus status,
  }) async {
    final key = ExplanationKey.fromVocabularyEntry(entry);
    await (_db.update(_db.vocabularyEntryTable)..where(
          (table) =>
              table.passageKey.equals(key.passageKey) &
              table.sentenceKey.equals(key.sentenceKey) &
              table.normalizedText.equals(key.normalizedText),
        ))
        .write(
          VocabularyEntryTableCompanion(
            status: Value(status.wireName),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ),
        );
  }

  @override
  Stream<List<VocabularyEntry>> watchVocabulary() => _vocabularyOrderedQuery()
      .watch()
      .map((rows) => rows.map(_mapVocabulary).toList(growable: false));

  @override
  Stream<List<VocabularyItem>> watchVocabularyItems({
    required String contentVersion,
  }) {
    late StreamController<List<VocabularyItem>> controller;
    StreamSubscription<List<VocabularyEntry>>? vocabularySubscription;
    StreamSubscription<List<Explanation>>? cacheSubscription;
    var vocabulary = const <VocabularyEntry>[];
    var caches = const <Explanation>[];
    var vocabularyReady = false;
    var cacheReady = false;

    void emit() {
      if (!vocabularyReady || !cacheReady || controller.isClosed) return;
      final byKey = {
        for (final cache in caches)
          ExplanationKey.fromExplanation(cache): cache,
      };
      controller.add([
        for (final entry in vocabulary)
          VocabularyItem(
            entry: entry,
            cached: byKey[ExplanationKey.fromVocabularyEntry(entry)],
            state: classifyVocabularyEntryState(
              entry: entry,
              cached: byKey[ExplanationKey.fromVocabularyEntry(entry)],
              contentVersion: contentVersion,
            ),
          ),
      ]);
    }

    controller = StreamController<List<VocabularyItem>>(
      onListen: () {
        vocabularySubscription = watchVocabulary().listen(
          (value) {
            vocabulary = value;
            vocabularyReady = true;
            emit();
          },
          onError: (Object error, StackTrace stackTrace) =>
              controller.addError(error, stackTrace),
        );
        cacheSubscription = _watchCaches().listen(
          (value) {
            caches = value;
            cacheReady = true;
            emit();
          },
          onError: (Object error, StackTrace stackTrace) =>
              controller.addError(error, stackTrace),
        );
      },
      onCancel: () async {
        await vocabularySubscription?.cancel();
        await cacheSubscription?.cancel();
      },
    );
    return controller.stream;
  }

  Future<Explanation> _saveCacheRow(Explanation explanation) async {
    final existing = await _cacheByKey(
      ExplanationKey.fromExplanation(explanation),
    ).getSingleOrNull();
    final now = DateTime.now().millisecondsSinceEpoch;
    final row = existing == null
        ? explanation.copyWith(updatedAt: now)
        : explanation.copyWith(
            id: existing.id,
            createdAt: existing.createdAt,
            updatedAt: now,
          );
    await _db
        .into(_db.explanationCacheTable)
        .insert(
          _toCacheCompanion(row),
          mode: existing == null ? InsertMode.insert : InsertMode.replace,
        );
    return row;
  }

  Future<void> _saveVocabularyRow(VocabularyEntry entry) async {
    final existing = await _vocabularyByKey(
      ExplanationKey.fromVocabularyEntry(entry),
    ).getSingleOrNull();
    final now = DateTime.now().millisecondsSinceEpoch;
    final row = existing == null
        ? entry.copyWith(updatedAt: now)
        : entry.copyWith(
            id: existing.id,
            createdAt: existing.createdAt,
            updatedAt: now,
          );
    await _db
        .into(_db.vocabularyEntryTable)
        .insert(
          _toVocabularyCompanion(row),
          mode: existing == null ? InsertMode.insert : InsertMode.replace,
        );
  }

  Selectable<ExplanationCacheRow> _cacheByKey(ExplanationKey key) {
    return _db.select(_db.explanationCacheTable)..where(
      (table) =>
          table.passageKey.equals(key.passageKey) &
          table.sentenceKey.equals(key.sentenceKey) &
          table.normalizedText.equals(key.normalizedText),
    );
  }

  Selectable<VocabularyEntryRow> _vocabularyByKey(ExplanationKey key) {
    return _db.select(_db.vocabularyEntryTable)..where(
      (table) =>
          table.passageKey.equals(key.passageKey) &
          table.sentenceKey.equals(key.sentenceKey) &
          table.normalizedText.equals(key.normalizedText),
    );
  }

  Selectable<ExplanationCacheRow> _cacheOrderedQuery() {
    return _db.select(_db.explanationCacheTable)..orderBy([
      (table) => OrderingTerm.asc(table.createdAt),
      (table) => OrderingTerm.asc(table.id),
    ]);
  }

  Selectable<VocabularyEntryRow> _vocabularyOrderedQuery() {
    return _db.select(_db.vocabularyEntryTable)..orderBy([
      (table) => OrderingTerm.asc(table.createdAt),
      (table) => OrderingTerm.asc(table.id),
    ]);
  }

  Stream<List<Explanation>> _watchCaches() => _cacheOrderedQuery().watch().map(
    (rows) => rows.map(_mapCache).toList(growable: false),
  );

  Explanation _mapCache(ExplanationCacheRow row) => Explanation(
    id: row.id,
    passageKey: row.passageKey,
    sentenceKey: row.sentenceKey,
    paragraphKey: row.paragraphKey,
    selectedText: row.selectedText,
    normalizedText: row.normalizedText,
    lemma: row.lemma,
    contextMeaning: row.contextMeaning,
    morphology: row.morphology,
    usage: row.usage,
    reasoning: row.reasoning,
    reasoningMs: row.reasoningMs,
    modelName: row.modelName,
    thinkingEffort: ThinkingEffortWire.fromWire(row.thinkingEffort),
    contentVersion: row.contentVersion,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  VocabularyEntry _mapVocabulary(VocabularyEntryRow row) => VocabularyEntry(
    id: row.id,
    passageKey: row.passageKey,
    sentenceKey: row.sentenceKey,
    paragraphKey: row.paragraphKey,
    selectedText: row.selectedText,
    normalizedText: row.normalizedText,
    startOffset: row.startOffset,
    endOffset: row.endOffset,
    status: VocabularyStatusWire.fromWire(row.status),
    contentVersion: row.contentVersion,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  ExplanationCacheTableCompanion _toCacheCompanion(Explanation explanation) =>
      ExplanationCacheTableCompanion.insert(
        id: explanation.id,
        passageKey: explanation.passageKey,
        sentenceKey: explanation.sentenceKey,
        paragraphKey: explanation.paragraphKey,
        selectedText: explanation.selectedText,
        normalizedText: explanation.normalizedText,
        lemma: explanation.lemma,
        contextMeaning: explanation.contextMeaning,
        morphology: Value(explanation.morphology),
        usage: Value(explanation.usage),
        reasoning: Value(explanation.reasoning),
        reasoningMs: Value(explanation.reasoningMs),
        modelName: explanation.modelName,
        thinkingEffort: explanation.thinkingEffort.wireName,
        contentVersion: explanation.contentVersion,
        createdAt: explanation.createdAt,
        updatedAt: explanation.updatedAt,
      );

  VocabularyEntryTableCompanion _toVocabularyCompanion(VocabularyEntry entry) =>
      VocabularyEntryTableCompanion.insert(
        id: entry.id,
        passageKey: entry.passageKey,
        sentenceKey: entry.sentenceKey,
        paragraphKey: entry.paragraphKey,
        selectedText: entry.selectedText,
        normalizedText: entry.normalizedText,
        startOffset: entry.startOffset,
        endOffset: entry.endOffset,
        status: entry.status.wireName,
        contentVersion: entry.contentVersion,
        createdAt: entry.createdAt,
        updatedAt: entry.updatedAt,
      );
}
