import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/bootstrap.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/library/library_screen.dart';
import 'package:readingbook/methods/learning_route_screen.dart';
import 'package:readingbook/methods/method_document_screen.dart';
import 'package:readingbook/questions/question_screen.dart';
import 'package:readingbook/reader/reader_screen.dart';
import 'package:readingbook/settings/settings_controller.dart';
import 'package:readingbook/shared/theme.dart';
import 'package:readingbook/vocabulary/vocabulary_screen.dart';

import 'fakes.dart';
import 'question_fixtures.dart';

Future<AppDependencies> _dependencies({
  PassageContent? content,
  FakeContentRepository? contentRepository,
}) async {
  final progressRepository = FakeProgressRepository();
  final settingsController = SettingsController(progressRepository);
  await settingsController.load();
  final explanationStore = FakeExplanationStore();
  addTearDown(settingsController.dispose);
  addTearDown(progressRepository.dispose);
  addTearDown(explanationStore.dispose);
  return AppDependencies(
    contentRepository:
        contentRepository ?? FakeContentRepository(content ?? contentFixture()),
    progressRepository: progressRepository,
    settingsController: settingsController,
    contentVersion: 'test',
    aiConfigRepository: FakeAiConfigRepository(),
    explanationStore: explanationStore,
    questionChatRepository: FakeQuestionChatRepository(),
    aiGateway: FakeAiGateway(),
    dispose: () async {},
  );
}

Future<void> _pump(WidgetTester tester, Widget home) => tester.pumpWidget(
  MaterialApp(theme: AppTheme.build(ReaderTheme.paper), home: home),
);

void main() {
  testWidgets('学习路线进入方法模块、文档与决策向导', (tester) async {
    final dependencies = await _dependencies();
    await tester.binding.setSurfaceSize(const Size(800, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pump(tester, LearningRouteScreen(dependencies: dependencies));
    await tester.pumpAndSettle();

    expect(find.text('学习路线'), findsOneWidget);
    expect(find.text('你现在卡在哪'), findsOneWidget);
    expect(find.text('时间不够 / 不会安排'), findsOneWidget);
    expect(find.byKey(const ValueKey('route-problem-reading')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('route-problem-reading')));
    await tester.pumpAndSettle();

    expect(find.text('阅读'), findsOneWidget);
    expect(find.textContaining('作者：王无术'), findsOneWidget);
    expect(
      find.textContaining('阅读的核心框架正文', findRichText: true),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('module-open-wizard')), findsOneWidget);
    expect(find.byKey(const ValueKey('module-chapter-ch01')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('module-open-cheatsheet')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('module-chapter-ch01')));
    await tester.pumpAndSettle();
    expect(find.text('阅读第一章'), findsOneWidget);
    expect(find.textContaining('第一章正文', findRichText: true), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    final cheatsheet = find.byKey(const ValueKey('module-open-cheatsheet'));
    await tester.ensureVisible(cheatsheet);
    await tester.pumpAndSettle();
    await tester.tap(cheatsheet);
    await tester.pumpAndSettle();
    expect(find.text('速查'), findsOneWidget);
    expect(find.textContaining('速查正文', findRichText: true), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    final wizardEntry = find.byKey(const ValueKey('module-open-wizard'));
    await tester.ensureVisible(wizardEntry);
    await tester.pumpAndSettle();
    await tester.tap(wizardEntry);
    await tester.pumpAndSettle();

    expect(find.text('阅读决策向导'), findsOneWidget);
    expect(find.text('这道题现在是什么情况？'), findsOneWidget);
    expect(find.byKey(const ValueKey('wizard-result')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('wizard-option-reading-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('wizard-result')), findsOneWidget);
    expect(find.text('进入四层选项比对'), findsOneWidget);
    expect(find.textContaining('先不看选项', findRichText: true), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('wizard-option-reading-2')));
    await tester.pumpAndSettle();
    expect(find.text('弃句，向下读'), findsOneWidget);
  });

  testWidgets('目录页冲刺方法入口打开学习路线', (tester) async {
    final dependencies = await _dependencies();
    await _pump(tester, LibraryScreen(dependencies: dependencies));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('library-open-methods')));
    await tester.pumpAndSettle();

    expect(find.text('学习路线'), findsOneWidget);
    expect(find.text('你现在卡在哪'), findsOneWidget);
  });

  testWidgets('题目页阅读方法入口直接打开阅读决策向导', (tester) async {
    final content = contentFixture();
    final dependencies = await _dependencies(content: content);
    await _pump(
      tester,
      QuestionScreen(dependencies: dependencies, content: content),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('question-open-reading-method')),
    );
    await tester.pumpAndSettle();

    expect(find.text('阅读决策向导'), findsOneWidget);
    expect(find.text('这道题现在是什么情况？'), findsOneWidget);
  });

  testWidgets('生词本背词方法入口打开词汇方法模块', (tester) async {
    final dependencies = await _dependencies();
    await _pump(tester, VocabularyScreen(dependencies: dependencies));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('vocabulary-open-vocab-method')),
    );
    await tester.pumpAndSettle();

    expect(find.text('词汇'), findsOneWidget);
    expect(find.byKey(const ValueKey('module-open-wizard')), findsOneWidget);
    expect(
      find.textContaining('词汇的核心框架正文', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('阅读页更多菜单收纳阅读方法与设置', (tester) async {
    final content = contentFixture();
    final dependencies = await _dependencies(content: content);
    await _pump(
      tester,
      ReaderScreen(dependencies: dependencies, passageKey: content.passage.key),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('reader-more-menu')));
    await tester.pumpAndSettle();
    expect(find.text('阅读方法'), findsOneWidget);
    expect(find.text('设置'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('reader-open-method')));
    await tester.pumpAndSettle();

    expect(find.text('阅读'), findsOneWidget);
    expect(find.byKey(const ValueKey('module-open-wizard')), findsOneWidget);
    expect(
      find.textContaining('阅读的核心框架正文', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('学习路线按备考顺序列出五个方法模块', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dependencies = await _dependencies();
    await _pump(tester, LearningRouteScreen(dependencies: dependencies));
    await tester.pumpAndSettle();

    for (final key in ['planning', 'vocab', 'reading', 'cloze', 'writing']) {
      expect(find.byKey(ValueKey('route-problem-$key')), findsOneWidget);
      expect(find.byKey(ValueKey('route-timeline-$key')), findsOneWidget);
    }
  });

  testWidgets('方法文档渲染 Markdown 表格与列表', (tester) async {
    const document = MethodDocument(
      kind: MethodDocumentKind.cheatsheet,
      key: 'cheatsheet',
      title: '速查',
      summary: '',
      ordinal: 1,
      markdown: '| 层级 | 处理 |\n|---|---|\n| 正确 | 优先选 |\n\n- 列表项',
    );
    await _pump(tester, const MethodDocumentScreen(document: document));
    await tester.pumpAndSettle();

    expect(find.textContaining('优先选', findRichText: true), findsOneWidget);
    expect(find.textContaining('列表项', findRichText: true), findsOneWidget);
  });
}
