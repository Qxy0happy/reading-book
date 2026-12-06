import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../../domain/repositories.dart';
import 'progress_database.dart';

class DriftQuestionChatRepository implements QuestionChatRepository {
  DriftQuestionChatRepository(this._db);

  final ProgressDatabase _db;

  @override
  Stream<List<QuestionChatMessage>> watchMessages(
    String passageKey,
    int questionNumber,
  ) {
    final query = _db.select(_db.questionChatMessageTable)
      ..where(
        (table) =>
            table.passageKey.equals(passageKey) &
            table.questionNumber.equals(questionNumber),
      )
      ..orderBy([
        (table) => OrderingTerm.asc(table.createdAt),
        (table) => OrderingTerm.asc(table.id),
      ]);
    return query.watch().map((rows) => rows.map(_map).toList(growable: false));
  }

  @override
  Future<void> append(QuestionChatMessage message) async {
    await _db
        .into(_db.questionChatMessageTable)
        .insert(
          QuestionChatMessageTableCompanion.insert(
            id: message.id,
            passageKey: message.passageKey,
            questionNumber: message.questionNumber,
            role: message.role.wireName,
            content: message.content,
            modelName: Value(message.modelName),
            createdAt: message.createdAt,
          ),
        );
  }

  @override
  Future<void> clear(String passageKey, int questionNumber) async {
    await (_db.delete(_db.questionChatMessageTable)..where(
          (table) =>
              table.passageKey.equals(passageKey) &
              table.questionNumber.equals(questionNumber),
        ))
        .go();
  }

  @override
  Future<Set<int>> questionNumbersWithMessages(String passageKey) async {
    final rows = await _db
        .customSelect(
          'SELECT DISTINCT question_number FROM question_chat_message '
          'WHERE passage_key = ?',
          variables: [Variable.withString(passageKey)],
        )
        .get();
    return rows.map((row) => row.read<int>('question_number')).toSet();
  }

  QuestionChatMessage _map(QuestionChatMessageRow row) => QuestionChatMessage(
    id: row.id,
    passageKey: row.passageKey,
    questionNumber: row.questionNumber,
    role: QuestionChatRoleWire.fromWire(row.role),
    content: row.content,
    modelName: row.modelName,
    createdAt: row.createdAt,
  );
}
