import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../../domain/repositories.dart';
import '../progress/progress_database.dart';

class DriftVocabularyRepository implements VocabularyRepository {
  DriftVocabularyRepository(this._db);

  final ProgressDatabase _db;

  @override
  Stream<List<VocabularyEntry>> watchAll() => _orderedQuery().watch().map(
    (rows) => rows.map(_map).toList(growable: false),
  );

  @override
  Future<List<VocabularyEntry>> listAll() async =>
      (await _orderedQuery().get()).map(_map).toList(growable: false);

  @override
  Future<VocabularyEntry?> find({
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
  Future<void> save(VocabularyEntry entry) async {
    await _db.transaction(() async {
      final existing = await _byKey(
        passageKey: entry.passageKey,
        sentenceKey: entry.sentenceKey,
        normalizedText: entry.normalizedText,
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
            _toCompanion(row),
            mode: existing == null ? InsertMode.insert : InsertMode.replace,
          );
    });
  }

  @override
  Future<void> remove({
    required String passageKey,
    required String sentenceKey,
    required String normalizedText,
  }) async {
    await (_db.delete(_db.vocabularyEntryTable)..where(
          (table) =>
              table.passageKey.equals(passageKey) &
              table.sentenceKey.equals(sentenceKey) &
              table.normalizedText.equals(normalizedText),
        ))
        .go();
  }

  @override
  Future<void> setStatus({
    required String passageKey,
    required String sentenceKey,
    required String normalizedText,
    required VocabularyStatus status,
  }) async {
    await (_db.update(_db.vocabularyEntryTable)..where(
          (table) =>
              table.passageKey.equals(passageKey) &
              table.sentenceKey.equals(sentenceKey) &
              table.normalizedText.equals(normalizedText),
        ))
        .write(
          VocabularyEntryTableCompanion(
            status: Value(status.wireName),
            updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
          ),
        );
  }

  Selectable<VocabularyEntryRow> _byKey({
    required String passageKey,
    required String sentenceKey,
    required String normalizedText,
  }) {
    return _db.select(_db.vocabularyEntryTable)..where(
      (table) =>
          table.passageKey.equals(passageKey) &
          table.sentenceKey.equals(sentenceKey) &
          table.normalizedText.equals(normalizedText),
    );
  }

  Selectable<VocabularyEntryRow> _orderedQuery() {
    return _db.select(_db.vocabularyEntryTable)..orderBy([
      (table) => OrderingTerm.asc(table.createdAt),
      (table) => OrderingTerm.asc(table.id),
    ]);
  }

  VocabularyEntry _map(VocabularyEntryRow row) => VocabularyEntry(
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

  VocabularyEntryTableCompanion _toCompanion(VocabularyEntry entry) =>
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
