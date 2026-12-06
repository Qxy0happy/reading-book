import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/ai/ai_gateway.dart';
import 'package:readingbook/bootstrap.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/questions/question_chat_screen.dart';
import 'package:readingbook/settings/settings_controller.dart';
import 'package:readingbook/shared/theme.dart';

import 'fakes.dart';
import 'question_fixtures.dart';

Future<AppDependencies> _dependencies({
  FakeQuestionChatRepository? chat,
  FakeAiConfigRepository? config,
  FakeAiGateway? gateway,
}) async {
  final progress = FakeProgressRepository();
  final settings = SettingsController(progress);
  await settings.load();
  addTearDown(settings.dispose);
  addTearDown(progress.dispose);
  return AppDependencies(
    contentRepository: FakeContentRepository(contentFixture()),
    progressRepository: progress,
    settingsController: settings,
    contentVersion: 'test',
    aiConfigRepository:
        config ?? FakeAiConfigRepository(active: testActiveAiConfig()),
    explanationCacheRepository: FakeExplanationCacheRepository(),
    vocabularyRepository: FakeVocabularyRepository(),
    questionChatRepository: chat ?? FakeQuestionChatRepository(),
    aiGateway: gateway ?? FakeAiGateway(),
    dispose: () async {},
  );
}

Future<void> _pump(WidgetTester tester, AppDependencies dependencies) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(ReaderTheme.paper),
      home: QuestionChatScreen(
        dependencies: dependencies,
        content: contentFixture(),
        question: questionFixture(),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump();
}

void main() {
  testWidgets('显示题目上下文并可发送', (tester) async {
    final chat = FakeQuestionChatRepository();
    final gateway = FakeAiGateway();
    final dependencies = await _dependencies(chat: chat, gateway: gateway);
    await _pump(tester, dependencies);

    expect(find.text('第 21 题'), findsOneWidget);
    expect(find.text('答案：C'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('question-chat-config-banner')),
      findsNothing,
    );
    expect(find.textContaining('为什么答案是 C？'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '为什么选 C？');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('question-chat-send')));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    expect(gateway.chatRequests, hasLength(1));
    expect(chat.messages, hasLength(1));
    expect(find.text('为什么选 C？'), findsOneWidget);

    gateway.lastStream.add(const AiContentDelta('因为原文第 2 段。'));
    gateway.lastStream.add(
      const AiStreamCompleted(
        content: '因为原文第 2 段。',
        reasoning: '',
        modelName: 'fake-model',
        reasoningDuration: Duration.zero,
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump();

    expect(find.text('因为原文第 2 段。'), findsOneWidget);
  });

  testWidgets('没有 API 方案时显示配置入口', (tester) async {
    final dependencies = await _dependencies(
      config: FakeAiConfigRepository(active: null),
    );
    await _pump(tester, dependencies);

    expect(
      find.byKey(const ValueKey('question-chat-config-banner')),
      findsOneWidget,
    );
    expect(find.text('配置 API 方案'), findsOneWidget);
  });

  testWidgets('清空对话需要确认并删除记录', (tester) async {
    final chat = FakeQuestionChatRepository();
    await chat.append(
      QuestionChatMessage(
        id: 'old',
        passageKey: '2024-A-T1',
        questionNumber: 21,
        role: QuestionChatRole.user,
        content: '旧消息',
        modelName: null,
        createdAt: 1,
      ),
    );
    final dependencies = await _dependencies(chat: chat);
    await _pump(tester, dependencies);

    expect(find.text('旧消息'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('question-chat-clear')));
    await tester.pumpAndSettle();
    expect(find.text('清空对话？'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('question-chat-clear-confirm')));
    await tester.pumpAndSettle();

    expect(chat.messages, isEmpty);
    expect(find.text('旧消息'), findsNothing);
  });
}
