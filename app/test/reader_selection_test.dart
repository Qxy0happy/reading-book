import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/reader/text_selection.dart';
import 'package:readingbook/reader/widgets/passage_reader.dart';
import 'package:readingbook/shared/theme.dart';

const _text = 'First sentence here. Second sentence follows now.';
const _firstSentence = 'First sentence here.';
const _secondSentence = 'Second sentence follows now.';

Paragraph _paragraph() => const Paragraph(
  key: 'P01',
  ordinal: 1,
  label: null,
  headingEn: null,
  headingZh: null,
  speaker: null,
  textEn: _text,
  textZh: '第一句。第二句。',
  translationSource: 'source',
  translationStatus: 'source',
);

List<Sentence> _sentences() => const [
  Sentence(
    key: 'S01',
    ordinal: 1,
    textEn: _firstSentence,
    textZh: '第一句。',
    examNo: null,
  ),
  Sentence(
    key: 'S02',
    ordinal: 2,
    textEn: _secondSentence,
    textZh: '第二句。',
    examNo: null,
  ),
];

ParagraphSelectionMapper _mapper() => ParagraphSelectionMapper.build(
  passageKey: 'passage',
  paragraph: _paragraph(),
  sentences: _sentences(),
);

Future<void> _pumpBlock(
  WidgetTester tester, {
  ParagraphSelectionMapper? mapper,
  bool expanded = false,
  ValueChanged<TextSelectionInfo>? onExplain,
  VoidCallback? onToggleTranslation,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(ReaderTheme.paper),
      home: Scaffold(
        body: SingleChildScrollView(
          child: ParagraphBlock(
            paragraph: _paragraph(),
            selectionMapper: mapper ?? _mapper(),
            expanded: expanded,
            settings: ReaderSettings.defaults,
            onExplain: onExplain ?? (_) {},
            onToggleTranslation: onToggleTranslation ?? () {},
          ),
        ),
      ),
    ),
  );
}

Future<void> _showToolbar(
  WidgetTester tester, {
  required int start,
  required int end,
}) async {
  final state = tester.state<EditableTextState>(find.byType(EditableText));
  state.userUpdateTextEditingValue(
    TextEditingValue(
      text: state.textEditingValue.text,
      selection: TextSelection(baseOffset: start, extentOffset: end),
    ),
    SelectionChangedCause.toolbar,
  );
  await tester.pump();
  expect(state.showToolbar(), isTrue);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('长按英文正文弹出工具栏并出现「解释」', (tester) async {
    await _pumpBlock(tester);
    final textRect = tester.getRect(find.byType(SelectableText));
    await tester.longPressAt(textRect.topLeft + const Offset(20, 12));
    await tester.pumpAndSettle();
    expect(find.text('解释'), findsOneWidget);
    final toolbar = tester.widget<AdaptiveTextSelectionToolbar>(
      find.byType(AdaptiveTextSelectionToolbar),
    );
    expect(toolbar.buttonItems, hasLength(1));
    expect(toolbar.buttonItems!.single.label, '解释');
  });

  testWidgets('英文正文可选择，1–5 词同句时工具栏出现「解释」并回调', (tester) async {
    TextSelectionInfo? captured;
    await _pumpBlock(tester, onExplain: (info) => captured = info);

    expect(find.byType(SelectableText), findsOneWidget);

    await _showToolbar(tester, start: 0, end: 'First sentence'.length);
    expect(find.text('解释'), findsOneWidget);

    await tester.tap(find.text('解释'));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.selectedText, 'First sentence');
    expect(captured!.sentenceKey, 'S01');
    expect(find.text('解释'), findsNothing);
  });

  testWidgets('超过 5 词时工具栏不出现「解释」', (tester) async {
    const longText = 'One two three four five six seven.';
    final longParagraph = const Paragraph(
      key: 'P02',
      ordinal: 1,
      label: null,
      headingEn: null,
      headingZh: null,
      speaker: null,
      textEn: longText,
      textZh: null,
      translationSource: 'source',
      translationStatus: 'source',
    );
    final mapper = ParagraphSelectionMapper.build(
      passageKey: 'passage',
      paragraph: longParagraph,
      sentences: const [
        Sentence(
          key: 'S01',
          ordinal: 1,
          textEn: longText,
          textZh: null,
          examNo: null,
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(ReaderTheme.paper),
        home: Scaffold(
          body: ParagraphBlock(
            paragraph: longParagraph,
            selectionMapper: mapper,
            expanded: false,
            settings: ReaderSettings.defaults,
            onExplain: (_) {},
            onToggleTranslation: () {},
          ),
        ),
      ),
    );

    await _showToolbar(
      tester,
      start: 0,
      end: 'One two three four five six'.length,
    );
    expect(find.text('解释'), findsNothing);
    expect(find.byType(AdaptiveTextSelectionToolbar), findsNothing);
  });

  testWidgets('跨句选区不出现「解释」', (tester) async {
    await _pumpBlock(tester);
    await _showToolbar(
      tester,
      start: _text.indexOf('here.'),
      end: _text.indexOf('Second') + 'Second'.length,
    );
    expect(find.text('解释'), findsNothing);
    expect(find.byType(AdaptiveTextSelectionToolbar), findsNothing);
  });

  testWidgets('不可映射的段落不出现「解释」', (tester) async {
    final mapper = ParagraphSelectionMapper.build(
      passageKey: 'passage',
      paragraph: _paragraph(),
      sentences: const [
        Sentence(
          key: 'S01',
          ordinal: 1,
          textEn: 'Text that is not present.',
          textZh: null,
          examNo: null,
        ),
      ],
    );
    await _pumpBlock(tester, mapper: mapper);
    expect(mapper.isMappable, isFalse);
    await _showToolbar(tester, start: 0, end: 'First'.length);
    expect(find.text('解释'), findsNothing);
    expect(find.byType(AdaptiveTextSelectionToolbar), findsNothing);
  });

  testWidgets('中文译文不可选择，且区域点击可收起', (tester) async {
    var toggles = 0;
    await _pumpBlock(
      tester,
      expanded: true,
      onToggleTranslation: () => toggles++,
    );

    expect(find.text('第一句。第二句。'), findsOneWidget);
    expect(find.byType(SelectableText), findsOneWidget);

    await tester.tap(find.text('第一句。第二句。'));
    expect(toggles, 1);

    await tester.tap(find.byKey(const ValueKey('translation-toggle-P01')));
    expect(toggles, 2);
  });
}
