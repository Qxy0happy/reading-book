import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../../domain/repositories.dart';
import '../progress/progress_database.dart';

class DriftExplanationCacheRepository implements ExplanationCacheRepository {
  DriftExplanationCacheRepository(this._db);

  final ProgressDatabase _db;

  @override
  Future<Explanation?> find({
    required String passageKey,
    required String sentenceKey,
    required String normalizedText,
  }) async {
    final row = await _byKey(
      passageKey: passageKey,
      sentenceKey: sentenceKey,
      normalizedText: normalizedText,
    ).getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Stream<List<Explanation>> watchAll() => _orderedQuery().watch().map(
    (rows) => rows.map(_map).toList(growable: false),
  );

  @override
  Future<List<Explanation>> listAll() async =>
      (await _orderedQuery().get()).map(_map).toList(growable: false);

  @override
  Future<void> save(Explanation explanation) async {
    await _db.transaction(() async {
      final existing = await _byKey(
        passageKey: explanation.passageKey,
        sentenceKey: explanation.sentenceKey,
        normalizedText: explanation.normalizedText,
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
            _toCompanion(row),
            mode: existing == null ? InsertMode.insert : InsertMode.replace,
          );
    });
  }

  Selectable<ExplanationCacheRow> _byKey({
    required String passageKey,
    required String sentenceKey,
    required String normalizedText,
  }) {
    return _db.select(_db.explanationCacheTable)..where(
      (table) =>
          table.passageKey.equals(passageKey) &
          table.sentenceKey.equals(sentenceKey) &
          table.normalizedText.equals(normalizedText),
    );
  }

  Selectable<ExplanationCacheRow> _orderedQuery() {
    return _db.select(_db.explanationCacheTable)..orderBy([
      (table) => OrderingTerm.asc(table.createdAt),
      (table) => OrderingTerm.asc(table.id),
    ]);
  }

  Explanation _map(ExplanationCacheRow row) => Explanation(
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

  ExplanationCacheTableCompanion _toCompanion(Explanation explanation) =>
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
}
