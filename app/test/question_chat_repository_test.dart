import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/data/progress/progress_database.dart';
import 'package:readingbook/data/progress/question_chat_repository_impl.dart';
import 'package:readingbook/domain/models.dart';

QuestionChatMessage _message({
  required String id,
  required int number,
  required QuestionChatRole role,
  required int createdAt,
}) => QuestionChatMessage(
  id: id,
  passageKey: '2024-A-T1',
  questionNumber: number,
  role: role,
  content: id,
  modelName: role == QuestionChatRole.assistant ? 'fake-model' : null,
  createdAt: createdAt,
);

void main() {
  late ProgressDatabase db;
  late DriftQuestionChatRepository repository;

  setUp(() {
    db = ProgressDatabase(NativeDatabase.memory());
    repository = DriftQuestionChatRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('按题保存、读取、清空并列出有记录的题号', () async {
    await repository.append(
      _message(id: 'u1', number: 21, role: QuestionChatRole.user, createdAt: 1),
    );
    await repository.append(
      _message(
        id: 'a1',
        number: 21,
        role: QuestionChatRole.assistant,
        createdAt: 2,
      ),
    );
    await repository.append(
      _message(id: 'u2', number: 22, role: QuestionChatRole.user, createdAt: 3),
    );

    final messages = await repository.watchMessages('2024-A-T1', 21).first;
    expect(messages.map((message) => message.id), ['u1', 'a1']);
    expect(messages.first.role, QuestionChatRole.user);
    expect(messages.last.modelName, 'fake-model');
    expect(await repository.questionNumbersWithMessages('2024-A-T1'), {21, 22});

    await repository.clear('2024-A-T1', 21);
    expect(await repository.watchMessages('2024-A-T1', 21).first, isEmpty);
    expect(await repository.questionNumbersWithMessages('2024-A-T1'), {22});
  });
}
