import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/app.dart';
import 'package:readingbook/bootstrap.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('阅读页到题目页再到问 AI 的完整路径', (tester) async {
    final support = await Directory.systemTemp.createTemp('readingbook_e2e_');
    final dependencies = await bootstrap(supportDirectory: support);
    addTearDown(() async {
      await support.delete(recursive: true);
    });

    await tester.pumpWidget(ReadingBookApp(dependencies: dependencies));
    await tester.pumpAndSettle();

    expect(find.text('阅读本'), findsOneWidget);
    final firstPassage = find.byType(ListTile).first;
    expect(firstPassage, findsOneWidget);
    await tester.tap(firstPassage);
    await tester.pumpAndSettle();

    final questionEntry = find.byKey(const ValueKey('reader-open-questions'));
    expect(questionEntry, findsOneWidget);
    await tester.tap(questionEntry);
    await tester.pumpAndSettle();

    expect(find.text('题目'), findsWidgets);
    final reveal = find.byKey(const ValueKey('question-reveal-21'));
    expect(reveal, findsOneWidget);
    await tester.ensureVisible(reveal);
    await tester.tap(reveal);
    await tester.pumpAndSettle();

    expect(find.text('答案：C'), findsOneWidget);
    expect(find.textContaining('资料解析'), findsWidgets);

    final chatEntry = find.byKey(const ValueKey('question-chat-21'));
    expect(chatEntry, findsOneWidget);
    await tester.dragUntilVisible(
      chatEntry,
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(chatEntry);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('问 AI · 第 21 题'), findsOneWidget);
    expect(find.text('第 21 题'), findsOneWidget);
    expect(find.byKey(const ValueKey('question-chat-send')), findsOneWidget);
    expect(find.byKey(const ValueKey('question-chat-clear')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await dependencies.dispose();
  });
}
