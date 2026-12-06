import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/bootstrap.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/reader/reader_screen.dart';
import 'package:readingbook/settings/settings_controller.dart';
import 'package:readingbook/shared/theme.dart';

import 'fakes.dart';
import 'question_fixtures.dart';

PassageContent _sampleContent({List<Question> questions = const []}) {
  const paragraphs = [
    Paragraph(
      key: '2024-A-T1-P01',
      ordinal: 1,
      label: null,
      headingEn: null,
      headingZh: null,
      speaker: null,
      textEn: 'First English paragraph.',
      textZh: '第一段译文。',
      translationSource: 'huangpishu',
      translationStatus: 'source',
    ),
    Paragraph(
      key: '2024-A-T1-P02',
      ordinal: 2,
      label: null,
      headingEn: null,
      headingZh: null,
      speaker: null,
      textEn: 'Second English paragraph.',
      textZh: '第二段译文。',
      translationSource: 'huangpishu',
      translationStatus: 'source',
    ),
  ];
  return PassageContent(
    passage: const Passage(
      key: '2024-A-T1',
      year: 2024,
      part: 'A',
      textNo: 1,
      titleZh: '测试文章',
      titleEn: 'A Test Article',
      sourceNote: 'Test source',
      wordCount: 10,
      partBType: null,
      displayOrder: 1,
    ),
    paragraphs: paragraphs,
    sentencesByParagraph: const {
      '2024-A-T1-P01': [
        Sentence(
          key: '2024-A-T1-P01-S01',
          ordinal: 1,
          textEn: 'First English paragraph.',
          textZh: '第一段译文。',
          examNo: null,
        ),
      ],
      '2024-A-T1-P02': [
        Sentence(
          key: '2024-A-T1-P02-S01',
          ordinal: 1,
          textEn: 'Second English paragraph.',
          textZh: '第二段译文。',
          examNo: null,
        ),
      ],
    },
    gaps: const [],
    options: const [],
    questions: questions,
  );
}

Future<(FakeProgressRepository, SettingsController)> _pumpReader(
  WidgetTester tester, {
  PassageContent? content,
}) async {
  final contentRepository = FakeContentRepository(content ?? _sampleContent());
  final progressRepository = FakeProgressRepository();
  final settingsController = SettingsController(progressRepository);
  await settingsController.load();
  addTearDown(settingsController.dispose);
  addTearDown(progressRepository.dispose);

  final dependencies = AppDependencies(
    contentRepository: contentRepository,
    progressRepository: progressRepository,
    settingsController: settingsController,
    contentVersion: 'test',
    aiConfigRepository: FakeAiConfigRepository(),
    explanationCacheRepository: FakeExplanationCacheRepository(),
    vocabularyRepository: FakeVocabularyRepository(),
    questionChatRepository: FakeQuestionChatRepository(),
    aiGateway: FakeAiGateway(),
    dispose: () async {},
  );

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(ReaderTheme.paper),
      home: ReaderScreen(dependencies: dependencies, passageKey: '2024-A-T1'),
    ),
  );
  await tester.pumpAndSettle();
  return (progressRepository, settingsController);
}

void main() {
  testWidgets('英文正文可选择，点按英文不再切换译文', (tester) async {
    await _pumpReader(tester);

    expect(find.byType(SelectableText), findsNWidgets(2));
    expect(find.text('第一段译文。'), findsNothing);

    await tester.tap(find.text('First English paragraph.'));
    await tester.pumpAndSettle();

    expect(find.text('第一段译文。'), findsNothing);
  });

  testWidgets('段末译文按钮切换，中文区域点击可收起', (tester) async {
    await _pumpReader(tester);

    await tester.tap(
      find.byKey(const ValueKey('translation-toggle-2024-A-T1-P01')),
    );
    await tester.pumpAndSettle();

    expect(find.text('第一段译文。'), findsOneWidget);
    expect(find.text('第二段译文。'), findsNothing);
    expect(find.text('收起译文'), findsOneWidget);

    await tester.tap(find.text('第一段译文。'));
    await tester.pumpAndSettle();

    expect(find.text('第一段译文。'), findsNothing);
    expect(find.text('收起译文'), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('translation-toggle-2024-A-T1-P01')),
    );
    await tester.pumpAndSettle();
    expect(find.text('第一段译文。'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('translation-toggle-2024-A-T1-P01')),
    );
    await tester.pumpAndSettle();
    expect(find.text('第一段译文。'), findsNothing);
  });

  testWidgets('全部显示与全部隐藏作用于所有段落', (tester) async {
    await _pumpReader(tester);

    await tester.tap(find.text('显示译文'));
    await tester.pumpAndSettle();

    expect(find.text('第一段译文。'), findsOneWidget);
    expect(find.text('第二段译文。'), findsOneWidget);
    expect(find.text('收起译文'), findsNWidgets(2));

    await tester.tap(find.text('隐藏译文'));
    await tester.pumpAndSettle();

    expect(find.text('第一段译文。'), findsNothing);
    expect(find.text('第二段译文。'), findsNothing);
    expect(find.text('译文'), findsNWidgets(2));
  });

  testWidgets('选中同句 1–5 词后点击「解释」打开释义弹层', (tester) async {
    await _pumpReader(tester);

    final state = tester.state<EditableTextState>(
      find.byType(EditableText).first,
    );
    state.userUpdateTextEditingValue(
      TextEditingValue(
        text: state.textEditingValue.text,
        selection: const TextSelection(
          baseOffset: 0,
          extentOffset: 'First English'.length,
        ),
      ),
      SelectionChangedCause.toolbar,
    );
    await tester.pump();
    expect(state.showToolbar(), isTrue);
    await tester.pumpAndSettle();

    await tester.tap(find.text('解释'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('explanation-sheet')), findsOneWidget);
    expect(
      find.text('First English paragraph.', findRichText: true),
      findsAtLeastNWidgets(1),
    );
    expect(find.text('尚未配置 API 方案或缺少 API Key'), findsOneWidget);
    expect(find.text('本句语境释义'), findsNothing);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('explanation-sheet')), findsNothing);
  });

  testWidgets('切换译文仍保存阅读进度，书签仍可添加与取消', (tester) async {
    final (progressRepository, _) = await _pumpReader(tester);

    await tester.tap(
      find.byKey(const ValueKey('translation-toggle-2024-A-T1-P01')),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(progressRepository.progress, hasLength(1));
    expect(
      progressRepository.progress.single.lastParagraphKey,
      '2024-A-T1-P01',
    );

    await tester.tap(find.byTooltip('添加书签'));
    await tester.pumpAndSettle();

    expect(progressRepository.bookmarks, hasLength(1));
    expect(progressRepository.bookmarks.single.paragraphKey, '2024-A-T1-P01');

    await tester.tap(find.byTooltip('取消书签'));
    await tester.pumpAndSettle();
    expect(progressRepository.bookmarks, isEmpty);
  });

  testWidgets('有题目时显示题目入口并打开题目页', (tester) async {
    await _pumpReader(
      tester,
      content: _sampleContent(questions: [questionFixture()]),
    );

    final entry = find.byKey(const ValueKey('reader-open-questions'));
    expect(entry, findsOneWidget);

    await tester.tap(entry);
    await tester.pumpAndSettle();

    expect(find.text('21. What is the main idea?'), findsOneWidget);
    expect(find.byKey(const ValueKey('question-reveal-21')), findsOneWidget);
  });
}
