import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/ai/ai_gateway.dart';
import 'package:readingbook/ai/ai_protocol.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/reader/explanation_controller.dart';
import 'package:readingbook/reader/text_selection.dart';
import 'package:readingbook/reader/widgets/explanation_sheet.dart';
import 'package:readingbook/shared/theme.dart';

import 'fakes.dart';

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

const _content =
    '词条原形：account for\n\n'
    '【本句语境释义】\n本句中表示“解释、说明”。\n\n'
    '【常用用法】\naccount for the delay';

const _reasoning = '先理解句子，再确定词义。';

ActiveAiConfig _active() => ActiveAiConfig(
  config: const AiConfig(
    id: 'config-1',
    name: 'DeepSeek',
    baseUrl: 'https://api.deepseek.com',
    model: 'deepseek-chat',
    thinkingEffort: ThinkingEffort.low,
    isActive: true,
    createdAt: 1,
    updatedAt: 1,
  ),
  apiKey: 'sk-secret',
);

class _TrackingController extends ExplanationController {
  _TrackingController({
    required super.query,
    required super.aiConfigRepository,
    required super.gateway,
    super.contentVersion = 'test',
    super.cacheRepository,
    super.vocabularyRepository,
    super.cachedOnly,
  });

  int disposeCount = 0;

  @override
  void dispose() {
    disposeCount++;
    super.dispose();
  }
}

Future<void> _pumpHost(
  WidgetTester tester,
  ExplanationController controller, {
  VoidCallback? onOpenApiSettings,
}) async {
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
                  onOpenApiSettings: onOpenApiSettings ?? () {},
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
  ExplanationController controller, {
  VoidCallback? onOpenApiSettings,
}) async {
  await _pumpHost(tester, controller, onOpenApiSettings: onOpenApiSettings);
  await tester.tap(find.text('打开'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _openWithProgress(
  WidgetTester tester,
  ExplanationController controller,
) async {
  await _pumpHost(tester, controller);
  await tester.tap(find.text('打开'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

void _setWindow(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _finish(
  WidgetTester tester,
  _TrackingController controller,
  FakeAiGateway gateway, {
  String content = _content,
  String reasoning = _reasoning,
  Duration duration = const Duration(milliseconds: 3200),
}) async {
  await tester.runAsync(() async {
    await controller.start();
    if (reasoning.isNotEmpty) {
      gateway.lastStream.add(AiReasoningDelta(reasoning));
    }
    gateway.lastStream.add(
      AiContentDelta(content, reasoningDuration: duration),
    );
    await pumpEventQueue();
    gateway.lastStream.add(
      AiStreamCompleted(
        content: content,
        reasoning: reasoning,
        modelName: 'deepseek-chat',
        reasoningDuration: duration,
      ),
    );
    await pumpEventQueue();
  });
}

_TrackingController _controller(
  FakeAiConfigRepository repository,
  FakeAiGateway gateway, {
  TextSelectionInfo query = _query,
  FakeExplanationCacheRepository? cacheRepository,
  FakeVocabularyRepository? vocabularyRepository,
  bool cachedOnly = false,
}) => _TrackingController(
  query: query,
  aiConfigRepository: repository,
  gateway: gateway,
  cacheRepository: cacheRepository,
  vocabularyRepository: vocabularyRepository,
  cachedOnly: cachedOnly,
);

Explanation _cachedExplanation({
  String contextMeaning = '旧释义。',
  String modelName = 'cached-model',
  String contentVersion = 'test',
}) => Explanation(
  id: 'cache-old',
  passageKey: _query.passageKey,
  sentenceKey: _query.sentenceKey,
  paragraphKey: _query.paragraphKey,
  selectedText: _query.selectedText,
  normalizedText: _query.normalizedText,
  lemma: 'account for',
  contextMeaning: contextMeaning,
  reasoning: _reasoning,
  reasoningMs: 2500,
  modelName: modelName,
  thinkingEffort: ThinkingEffort.high,
  contentVersion: contentVersion,
  createdAt: 111,
  updatedAt: 111,
);

void main() {
  late FakeAiConfigRepository repository;
  late FakeAiGateway gateway;

  setUp(() {
    repository = FakeAiConfigRepository(active: _active());
    gateway = FakeAiGateway();
  });

  testWidgets('完成后显示词条原形、原文标注、三节与页脚', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _controller(repository, gateway);
    await _finish(tester, controller, gateway);
    expect(controller.phase, ExplanationPhase.completed);
    await _open(tester, controller);

    expect(find.text('account for'), findsOneWidget);
    expect(find.text('原文: Accounted for'), findsOneWidget);
    expect(find.text('本句语境释义'), findsOneWidget);
    expect(find.textContaining('解释、说明'), findsOneWidget);
    expect(find.text('构词方法'), findsNothing);
    expect(find.text('常用用法'), findsOneWidget);
    expect(find.textContaining('account for the delay'), findsOneWidget);
    expect(find.textContaining('IPA'), findsNothing);
    expect(find.textContaining('deepseek-chat'), findsOneWidget);
    expect(find.textContaining('实时生成'), findsOneWidget);
    expect(find.byIcon(Icons.star_border), findsOneWidget);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('正文出现后推理折叠为单行耗时条并可展开收起', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _controller(repository, gateway);
    await _finish(tester, controller, gateway);
    await _open(tester, controller);

    final seconds = (controller.reasoningDuration!.inMilliseconds / 1000)
        .toStringAsFixed(1);
    expect(find.text('已完成思考 · ${seconds}s'), findsOneWidget);
    expect(find.text(_reasoning), findsNothing);

    await tester.tap(
      find.byKey(const ValueKey('explanation-reasoning-toggle')),
    );
    await tester.pumpAndSettle();
    expect(find.text(_reasoning), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('explanation-reasoning-toggle')),
    );
    await tester.pumpAndSettle();
    expect(find.text(_reasoning), findsNothing);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('流式中推理预览限高，正文开始后折叠并逐段出现', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _controller(repository, gateway);
    await tester.runAsync(() async {
      await controller.start();
      gateway.lastStream.add(const AiReasoningDelta('先理解句子。'));
      await pumpEventQueue();
    });

    await _openWithProgress(tester, controller);

    expect(
      find.byKey(const ValueKey('explanation-reasoning-preview')),
      findsOneWidget,
    );
    expect(find.text('已完成思考'), findsNothing);

    gateway.lastStream.add(
      const AiContentDelta(
        '词条原形：account for\n',
        reasoningDuration: Duration(milliseconds: 3200),
      ),
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey('explanation-reasoning-preview')),
      findsOneWidget,
    );
    expect(find.textContaining('已完成思考'), findsNothing);
    expect(controller.reasoningExpanded, isTrue);

    gateway.lastStream.add(const AiContentDelta('【本句语境释义】\n本句中'));
    await tester.pump();

    expect(find.textContaining('已完成思考 ·'), findsOneWidget);
    expect(find.textContaining('本句中'), findsOneWidget);
    expect(find.byKey(const ValueKey('explanation-morphology')), findsNothing);

    gateway.lastStream.add(
      const AiContentDelta('表示“解释”。\n【常用用法】\naccount for the delay'),
    );
    await tester.pump();
    expect(find.textContaining('解释'), findsOneWidget);
    expect(find.text('常用用法'), findsOneWidget);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('未配置时显示配置引导且可跳转设置', (tester) async {
    _setWindow(tester, const Size(800, 600));
    repository.active = null;
    final controller = _controller(repository, gateway);
    var settingsOpened = 0;

    await _open(tester, controller, onOpenApiSettings: () => settingsOpened++);

    expect(find.text('尚未配置 API 方案或缺少 API Key'), findsOneWidget);
    expect(find.text('配置 API 方案'), findsOneWidget);
    expect(gateway.requests, isEmpty);

    await tester.tap(find.text('配置 API 方案'));
    await tester.pump();
    expect(settingsOpened, 1);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('错误状态显示原因、重试与检查设置', (tester) async {
    _setWindow(tester, const Size(800, 600));
    gateway.error = const AiException(
      kind: AiErrorKind.unauthorized,
      message: 'Invalid key',
      statusCode: 401,
    );
    final controller = _controller(repository, gateway);
    await tester.runAsync(() async {
      await controller.start();
      await pumpEventQueue();
    });
    var settingsOpened = 0;

    await _open(tester, controller, onOpenApiSettings: () => settingsOpened++);

    expect(find.text('API Key 无效或无权限'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.text('检查 API 设置'), findsOneWidget);

    await tester.tap(find.text('检查 API 设置'));
    await tester.pump();
    expect(settingsOpened, 1);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('关闭流式弹层取消请求并只释放一次 controller', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _controller(repository, gateway);
    await tester.runAsync(() async {
      await controller.start();
      gateway.lastStream.add(const AiReasoningDelta('思考中'));
      await pumpEventQueue();
    });

    await _openWithProgress(tester, controller);
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('explanation-sheet')), findsNothing);
    expect(controller.disposeCount, 1);
    expect(gateway.cancelled, isTrue);
  });

  testWidgets('打开弹层只启动一次流式请求', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _controller(repository, gateway);
    await controller.start();
    await _openWithProgress(tester, controller);

    expect(controller.phase, ExplanationPhase.streaming);
    expect(gateway.requests, hasLength(1));

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('弹层宽度为 88% 窗口且不超过 640', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final first = _controller(repository, gateway);
    await _finish(tester, first, gateway);
    await _open(tester, first);
    final size = tester.getSize(
      find.byKey(const ValueKey('explanation-sheet')),
    );
    expect(size.width, 640);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();

    _setWindow(tester, const Size(500, 600));
    final second = _controller(repository, gateway);
    await _finish(tester, second, gateway);
    await _open(tester, second);
    final narrow = tester.getSize(
      find.byKey(const ValueKey('explanation-sheet')),
    );
    expect(narrow.width, closeTo(440, 0.01));

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('弹层高度不超过 75%，标题栏吸顶而正文内部滚动', (tester) async {
    _setWindow(tester, const Size(800, 400));
    final longContent = '词条原形：account for\n\n【本句语境释义】\n${'本句中表示解释说明。' * 30}';
    final controller = _controller(repository, gateway);
    await _finish(tester, controller, gateway, content: longContent);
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

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
  });

  testWidgets('遮罩与返回键关闭弹层并释放 controller', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _controller(repository, gateway);
    await _finish(tester, controller, gateway);
    await _open(tester, controller);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('explanation-sheet')), findsNothing);
    expect(controller.disposeCount, 1);

    final backController = _controller(repository, gateway);
    await _finish(tester, backController, gateway);
    await _open(tester, backController);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(backController.disposeCount, 1);
  });

  testWidgets('长句原句引用条默认两行，点击后展开全文', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final controller = _controller(repository, gateway, query: _longQuery);
    await _finish(tester, controller, gateway);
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

  testWidgets('缓存命中直接展示旧释义、缓存模型与缓存命中状态且不请求', (tester) async {
    _setWindow(tester, const Size(800, 600));
    repository.active = null;
    final cacheRepository = FakeExplanationCacheRepository();
    await cacheRepository.save(_cachedExplanation());
    final controller = _controller(
      repository,
      gateway,
      cacheRepository: cacheRepository,
    );
    await controller.start();
    var settingsOpened = 0;

    await _open(tester, controller, onOpenApiSettings: () => settingsOpened++);

    expect(find.text('旧释义。'), findsOneWidget);
    expect(find.textContaining('cached-model'), findsOneWidget);
    expect(find.textContaining('缓存命中'), findsOneWidget);
    expect(find.textContaining('实时生成'), findsNothing);
    expect(find.text('尚未配置 API 方案或缺少 API Key'), findsNothing);
    expect(gateway.requests, isEmpty);
    final regenerate = tester.widget<IconButton>(
      find.byKey(const ValueKey('explanation-regenerate')),
    );
    expect(regenerate.onPressed, isNull);

    expect(
      find.byKey(const ValueKey('explanation-config-banner')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('explanation-config-action')));
    await tester.pump();
    expect(settingsOpened, 1);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    await cacheRepository.dispose();
  });

  testWidgets('重新生成在流式中禁用，成功后更新页脚模型与状态', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final cacheRepository = FakeExplanationCacheRepository();
    await cacheRepository.save(_cachedExplanation());
    final controller = _controller(
      repository,
      gateway,
      cacheRepository: cacheRepository,
    );
    await controller.start();
    await _open(tester, controller);

    final buttonFinder = find.byKey(const ValueKey('explanation-regenerate'));
    expect(tester.widget<IconButton>(buttonFinder).onPressed, isNotNull);

    await tester.tap(buttonFinder);
    await tester.pump();

    expect(controller.phase, ExplanationPhase.streaming);
    expect(gateway.requests, hasLength(1));
    expect(tester.widget<IconButton>(buttonFinder).onPressed, isNull);

    await tester.runAsync(() async {
      gateway.lastStream.add(
        const AiContentDelta(
          _content,
          reasoningDuration: Duration(milliseconds: 3200),
        ),
      );
      gateway.lastStream.add(
        const AiStreamCompleted(
          content: _content,
          reasoning: _reasoning,
          modelName: 'deepseek-reasoner',
          reasoningDuration: Duration(milliseconds: 3200),
        ),
      );
      await pumpEventQueue();
    });
    await tester.pumpAndSettle();

    expect(find.textContaining('deepseek-reasoner'), findsOneWidget);
    expect(find.textContaining('实时生成'), findsOneWidget);
    expect(find.textContaining('缓存命中'), findsNothing);
    expect(find.textContaining('解释、说明'), findsOneWidget);
    expect(controller.explanation?.contextMeaning, contains('解释'));

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    await cacheRepository.dispose();
  });

  testWidgets('cachedOnly 打开不请求，缓存命中后可手动重新生成', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final cacheRepository = FakeExplanationCacheRepository();
    await cacheRepository.save(_cachedExplanation());
    final controller = _controller(
      repository,
      gateway,
      cacheRepository: cacheRepository,
      cachedOnly: true,
    );
    await controller.start();
    await _open(tester, controller);

    expect(gateway.requests, isEmpty);
    final buttonFinder = find.byKey(const ValueKey('explanation-regenerate'));
    expect(tester.widget<IconButton>(buttonFinder).onPressed, isNotNull);

    await tester.tap(buttonFinder);
    await tester.pump();
    expect(controller.phase, ExplanationPhase.streaming);
    expect(gateway.requests, hasLength(1));

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    await cacheRepository.dispose();
  });
  testWidgets('完成后星标可用，点击加入生词本变为实心并可再次移除', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final vocabularyRepository = FakeVocabularyRepository();
    final controller = _controller(
      repository,
      gateway,
      vocabularyRepository: vocabularyRepository,
    );
    await _finish(tester, controller, gateway);
    await _open(tester, controller);

    final star = find.byKey(const ValueKey('explanation-star'));
    expect(find.byIcon(Icons.star_border), findsOneWidget);
    expect(tester.widget<IconButton>(star).onPressed, isNotNull);

    await tester.tap(star);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(vocabularyRepository.entries, hasLength(1));
    expect(
      vocabularyRepository.entries.single.status,
      VocabularyStatus.learning,
    );

    await tester.tap(star);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.star_border), findsOneWidget);
    expect(vocabularyRepository.entries, isEmpty);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    await vocabularyRepository.dispose();
  });

  testWidgets('流式期间星标禁用，完成后启用', (tester) async {
    _setWindow(tester, const Size(800, 600));
    final vocabularyRepository = FakeVocabularyRepository();
    final controller = _controller(
      repository,
      gateway,
      vocabularyRepository: vocabularyRepository,
    );
    await tester.runAsync(() async {
      await controller.start();
      gateway.lastStream.add(const AiReasoningDelta('思考中'));
      await pumpEventQueue();
    });
    await _openWithProgress(tester, controller);

    final star = find.byKey(const ValueKey('explanation-star'));
    expect(tester.widget<IconButton>(star).onPressed, isNull);

    await tester.runAsync(() async {
      gateway.lastStream.add(
        const AiContentDelta(
          _content,
          reasoningDuration: Duration(milliseconds: 3200),
        ),
      );
      gateway.lastStream.add(
        const AiStreamCompleted(
          content: _content,
          reasoning: _reasoning,
          modelName: 'deepseek-chat',
          reasoningDuration: Duration(milliseconds: 3200),
        ),
      );
      await pumpEventQueue();
    });
    await tester.pumpAndSettle();

    expect(tester.widget<IconButton>(star).onPressed, isNotNull);

    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    await vocabularyRepository.dispose();
  });
}
