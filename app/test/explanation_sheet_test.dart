import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/reader/explanation_controller.dart';
import 'package:readingbook/reader/text_selection.dart';
import 'package:readingbook/reader/widgets/explanation_sheet.dart';
import 'package:readingbook/shared/theme.dart';

const _sentence = 'Accounted for, the results were clear.';
const _selected = 'Accounted for';

const _query = TextSelectionInfo(
  passageKey: 'passage',
  paragraphKey: 'paragraph',
  sentenceKey: 'sentence',
  selectedText: _selected,
  normalizedText: 'accounted for',
  startOffset: 0,
  endOffset: _selected.length,
  sentenceText: _sentence,
  sentenceTranslation: '考虑到这些结果，结论清晰。',
  paragraphText: _sentence,
);

const _longSentence =
    'This sentence is deliberately made long enough that it wraps well beyond '
    'two lines when the explanation sheet is laid out, so the collapsed quote '
    'bar has to clamp it and the expanded quote bar has to show all of it.';

const _longQuery = TextSelectionInfo(
  passageKey: 'passage',
  paragraphKey: 'paragraph',
  sentenceKey: 'sentence',
  selectedText: 'deliberately',
  normalizedText: 'deliberately',
  startOffset: 16,
  endOffset: 28,
  sentenceText: _longSentence,
  sentenceTranslation: null,
  paragraphText: _longSentence,
);

class _TrackingController extends ExplanationController {
  _TrackingController({super.query = _query});

  int disposeCount = 0;

  @override
  void dispose() {
    disposeCount++;
    super.dispose();
  }
}

Future<void> _pumpHost(
  WidgetTester tester,
  ExplanationController controller,
) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.build(ReaderTheme.paper),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () {
                showExplanationSheet(
                  context,
                  controller: controller,
                  onOpenApiSettings: () {},
                );
              },
              child: const Text('打开'),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _open(
  WidgetTester tester,
  ExplanationController controller,
) async {
  await _pumpHost(tester, controller);
  await tester.tap(find.text('打开'));
  await tester.pumpAndSettle();
}

void _setWindow(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('弹层显示查询词、原句与四个占位区', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _TrackingController();
    await _open(tester, controller);

    expect(find.text(_selected), findsOneWidget);
    expect(find.text(_sentence, findRichText: true), findsAtLeastNWidgets(1));
    expect(find.text('推理过程'), findsOneWidget);
    expect(find.text('本句语境释义'), findsOneWidget);
    expect(find.text('构词方法'), findsOneWidget);
    expect(find.text('常用用法'), findsOneWidget);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('弹层宽度为 88% 窗口且不超过 640', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _TrackingController();
    await _open(tester, controller);

    final size = tester.getSize(
      find.byKey(const ValueKey('explanation-sheet')),
    );
    expect(size.width, 640);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();

    _setWindow(tester, const Size(500, 600));
    final narrowController = _TrackingController();
    await _open(tester, narrowController);
    final narrowSize = tester.getSize(
      find.byKey(const ValueKey('explanation-sheet')),
    );
    expect(narrowSize.width, closeTo(440, 0.01));

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('弹层高度不超过 75%，标题栏吸顶而正文内部滚动', (tester) async {
    _setWindow(tester, const Size(800, 400));
    final controller = _TrackingController();
    await _open(tester, controller);

    final sheetSize = tester.getSize(
      find.byKey(const ValueKey('explanation-sheet')),
    );
    expect(sheetSize.height, lessThanOrEqualTo(300.01));
    expect(sheetSize.height, greaterThan(0));

    final headerBefore = tester.getTopLeft(
      find.byKey(const ValueKey('explanation-sheet-header')),
    );
    final quoteBefore = tester.getTopLeft(
      find.byKey(const ValueKey('explanation-sentence')),
    );

    await tester.drag(
      find.descendant(
        of: find.byKey(const ValueKey('explanation-sheet')),
        matching: find.byType(SingleChildScrollView),
      ),
      const Offset(0, -80),
    );
    await tester.pumpAndSettle();

    final headerAfter = tester.getTopLeft(
      find.byKey(const ValueKey('explanation-sheet-header')),
    );
    final quoteAfter = tester.getTopLeft(
      find.byKey(const ValueKey('explanation-sentence')),
    );
    expect(headerAfter, headerBefore);
    expect(quoteAfter.dy, lessThan(quoteBefore.dy));
  });

  testWidgets('右上角关闭弹层并只释放一次 controller', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _TrackingController();
    await _open(tester, controller);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('explanation-sheet')), findsNothing);
    expect(controller.disposeCount, 1);
  });

  testWidgets('点击遮罩关闭弹层并释放 controller', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _TrackingController();
    await _open(tester, controller);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('explanation-sheet')), findsNothing);
    expect(controller.disposeCount, 1);
  });

  testWidgets('返回键关闭弹层并释放 controller', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _TrackingController();
    await _open(tester, controller);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('explanation-sheet')), findsNothing);
    expect(controller.disposeCount, 1);
  });

  testWidgets('长句原句引用条默认两行，点击后展开全文', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _TrackingController(query: _longQuery);
    await _open(tester, controller);

    final quote = find.byKey(const ValueKey('explanation-sentence-text'));
    final collapsedHeight = tester.getSize(quote).height;

    await tester.tap(find.byKey(const ValueKey('explanation-sentence')));
    await tester.pumpAndSettle();
    final expandedHeight = tester.getSize(quote).height;

    expect(expandedHeight, greaterThan(collapsedHeight));

    await tester.tap(find.byKey(const ValueKey('explanation-sentence')));
    await tester.pumpAndSettle();
    expect(tester.getSize(quote).height, collapsedHeight);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });
}
