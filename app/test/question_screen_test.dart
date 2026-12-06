import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/bootstrap.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/questions/question_screen.dart';
import 'package:readingbook/settings/settings_controller.dart';
import 'package:readingbook/shared/theme.dart';

import 'fakes.dart';
import 'question_fixtures.dart';

Future<AppDependencies> _dependencies(
  PassageContent content, {
  FakeQuestionChatRepository? chatRepository,
}) async {
  final progress = FakeProgressRepository();
  final settings = SettingsController(progress);
  await settings.load();
  addTearDown(settings.dispose);
  addTearDown(progress.dispose);
  return AppDependencies(
    contentRepository: FakeContentRepository(content),
    progressRepository: progress,
    settingsController: settings,
    contentVersion: 'test',
    aiConfigRepository: FakeAiConfigRepository(),
    explanationCacheRepository: FakeExplanationCacheRepository(),
    vocabularyRepository: FakeVocabularyRepository(),
    questionChatRepository: chatRepository ?? FakeQuestionChatRepository(),
    aiGateway: FakeAiGateway(),
    dispose: () async {},
  );
}

Future<void> _pump(
  WidgetTester tester,
  PassageContent content, {
  FakeQuestionChatRepository? chatRepository,
}) async {
  final dependencies = await _dependencies(
    content,
    chatRepository: chatRepository,
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(ReaderTheme.paper),
      home: QuestionScreen(dependencies: dependencies, content: content),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('查看答案后显示答案、解析和问 AI 入口', (tester) async {
    await _pump(tester, contentFixture());

    expect(find.text('21. What is the main idea?'), findsOneWidget);
    expect(find.text('答案：C'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('question-reveal-21')));
    await tester.pumpAndSettle();

    expect(find.text('答案：C'), findsOneWidget);
    expect(find.text('资料解析正文。'), findsOneWidget);
    expect(find.byKey(const ValueKey('question-chat-21')), findsOneWidget);
  });

  testWidgets('长解析默认折叠并可展开', (tester) async {
    final longExplanation = List.generate(
      100,
      (index) => '第$index段解析内容。',
    ).join('\n');
    await _pump(
      tester,
      contentFixture(
        questions: [questionFixture(explanation: longExplanation)],
      ),
    );

    await tester.tap(find.byKey(const ValueKey('question-reveal-21')));
    await tester.pumpAndSettle();

    expect(find.text('展开全文'), findsOneWidget);
    expect(find.textContaining('第99段解析内容'), findsNothing);

    await tester.ensureVisible(
      find.byKey(const ValueKey('question-explanation-toggle-21')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('question-explanation-toggle-21')),
    );
    await tester.pumpAndSettle();

    expect(find.text('收起'), findsOneWidget);
    expect(find.textContaining('第99段解析内容'), findsOneWidget);
  });

  testWidgets('有历史对话时未查看答案也显示继续问 AI', (tester) async {
    final chat = FakeQuestionChatRepository();
    await chat.append(
      QuestionChatMessage(
        id: 'm1',
        passageKey: '2024-A-T1',
        questionNumber: 21,
        role: QuestionChatRole.user,
        content: '旧问题',
        modelName: null,
        createdAt: 1,
      ),
    );
    await _pump(tester, contentFixture(), chatRepository: chat);

    expect(find.byKey(const ValueKey('question-reveal-21')), findsOneWidget);
    expect(find.text('继续问 AI'), findsOneWidget);
    expect(find.text('答案：C'), findsNothing);
  });
}
