import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/ai/ai_gateway.dart';
import 'package:readingbook/data/ai/ai_config_repository_impl.dart';
import 'package:readingbook/data/progress/progress_database.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/settings/api_config_screen.dart';
import 'package:readingbook/settings/settings_controller.dart';
import 'package:readingbook/settings/settings_screen.dart';
import 'package:readingbook/shared/theme.dart';

import 'fakes.dart';

void main() {
  late ProgressDatabase db;
  late InMemorySecretStore secrets;
  late DriftAiConfigRepository repository;

  setUp(() {
    db = ProgressDatabase(NativeDatabase.memory());
    secrets = InMemorySecretStore();
    repository = DriftAiConfigRepository(db, secrets);
  });

  tearDown(() async {
    await db.close();
  });

  void useLargeView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpScreen(WidgetTester tester, {AiGateway? gateway}) async {
    useLargeView(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(ReaderTheme.paper),
        home: ApiConfigScreen(repository: repository, gateway: gateway),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openAddForm(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('api-config-add')));
    await tester.tap(find.byKey(const Key('api-config-add')));
    await tester.pumpAndSettle();
  }

  Future<void> fillForm(
    WidgetTester tester, {
    String name = 'DeepSeek',
    String baseUrl = 'https://api.deepseek.com',
    String key = 'sk-test',
    String model = 'deepseek-chat',
  }) async {
    await tester.enterText(find.byKey(const Key('api-config-name')), name);
    await tester.enterText(
      find.byKey(const Key('api-config-base-url')),
      baseUrl,
    );
    await tester.enterText(find.byKey(const Key('api-config-key')), key);
    await tester.enterText(find.byKey(const Key('api-config-model')), model);
  }

  Future<void> tapTest(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('api-config-test')));
    await tester.tap(find.byKey(const Key('api-config-test')));
    await tester.pumpAndSettle();
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('api-config-save')));
    await tester.tap(find.byKey(const Key('api-config-save')));
    await tester.pumpAndSettle();
  }

  http.Response okResponse() => http.Response(
    jsonEncode({
      'choices': [
        {
          'message': {'content': 'OK'},
        },
      ],
    }),
    200,
    headers: {'content-type': 'application/json'},
  );

  Text resultText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('api-config-test-result')));

  testWidgets('表单显示思考强度与 DeepSeek 映射提示，选择可保存', (tester) async {
    await pumpScreen(tester);
    await openAddForm(tester);

    expect(find.byKey(const Key('api-config-thinking-hint')), findsOneWidget);
    final hint = tester.widget<Text>(
      find.byKey(const Key('api-config-thinking-hint')),
    );
    expect(hint.data, contains('DeepSeek'));
    expect(hint.data, contains('不传参数'));
    expect(hint.data, contains('「中」与「高」'));
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(const Key('api-config-thinking-default')),
          )
          .selected,
      isTrue,
    );

    await tester.tap(find.byKey(const Key('api-config-thinking-low')));
    await tester.pump();
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const Key('api-config-thinking-low')))
          .selected,
      isTrue,
    );

    await fillForm(tester);
    await tapSave(tester);

    final configs = await repository.listConfigs();
    expect(configs.single.thinkingEffort, ThinkingEffort.low);
  });

  testWidgets('默认思考强度测试请求不包含 reasoning_effort', (tester) async {
    late http.Request captured;
    final gateway = AiGateway(
      clientFactory: () => MockClient((request) async {
        captured = request;
        return okResponse();
      }),
    );
    await pumpScreen(tester, gateway: gateway);
    await openAddForm(tester);
    await fillForm(tester, key: 'sk-form');

    await tapTest(tester);

    expect(resultText(tester).data, '连接成功');
    expect(captured.headers['authorization'], 'Bearer sk-form');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body.containsKey('reasoning_effort'), isFalse);
    expect(body['max_tokens'], 16);
    expect(body['stream'], isFalse);
  });

  testWidgets('测试连接发送当前表单思考强度', (tester) async {
    late http.Request captured;
    final gateway = AiGateway(
      clientFactory: () => MockClient((request) async {
        captured = request;
        return okResponse();
      }),
    );
    await pumpScreen(tester, gateway: gateway);
    await openAddForm(tester);
    await fillForm(tester);
    await tester.tap(find.byKey(const Key('api-config-thinking-high')));
    await tester.pump();

    await tapTest(tester);

    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['reasoning_effort'], 'high');
  });

  testWidgets('编辑时留空 Key，测试连接读取安全存储中的 Key', (tester) async {
    final saved = await repository.saveConfig(
      const AiConfigInput(
        name: 'DeepSeek',
        baseUrl: 'https://api.deepseek.com',
        model: 'deepseek-chat',
        apiKey: 'sk-stored',
      ),
    );
    late http.Request captured;
    final gateway = AiGateway(
      clientFactory: () => MockClient((request) async {
        captured = request;
        return okResponse();
      }),
    );
    await pumpScreen(tester, gateway: gateway);

    await tester.tap(find.byKey(Key('api-config-edit-${saved.id}')));
    await tester.pumpAndSettle();
    await tapTest(tester);

    expect(resultText(tester).data, '连接成功');
    expect(captured.headers['authorization'], 'Bearer sk-stored');
  });

  testWidgets('401 在原位显示错误且不泄露 API Key', (tester) async {
    final gateway = AiGateway(
      clientFactory: () => MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'message': 'Invalid key sk-leak-123'},
          }),
          401,
        ),
      ),
    );
    await pumpScreen(tester, gateway: gateway);
    await openAddForm(tester);
    await fillForm(tester, key: 'sk-leak-123');

    await tapTest(tester);

    final result = resultText(tester).data!;
    expect(result, contains('API Key 无效'));
    expect(result, contains('***'));
    expect(result, isNot(contains('sk-leak-123')));
  });

  testWidgets('未提供网关时不显示测试连接', (tester) async {
    final saved = await repository.saveConfig(
      const AiConfigInput(
        name: 'DeepSeek',
        baseUrl: 'https://api.deepseek.com',
        model: 'deepseek-chat',
        apiKey: 'sk-test',
      ),
    );
    await pumpScreen(tester);

    expect(find.byKey(Key('api-config-card-${saved.id}')), findsOneWidget);
    expect(find.byKey(Key('api-config-card-test-${saved.id}')), findsNothing);
  });

  testWidgets('设置页把网关传给 API 方案页', (tester) async {
    final saved = await repository.saveConfig(
      const AiConfigInput(
        name: 'DeepSeek',
        baseUrl: 'https://api.deepseek.com',
        model: 'deepseek-chat',
        apiKey: 'sk-test',
      ),
    );
    final progressRepository = FakeProgressRepository();
    final settingsController = SettingsController(progressRepository);
    await settingsController.load();
    addTearDown(() {
      settingsController.dispose();
      return progressRepository.dispose();
    });
    useLargeView(tester);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(ReaderTheme.paper),
        home: SettingsScreen(
          controller: settingsController,
          aiConfigRepository: repository,
          aiGateway: AiGateway(
            clientFactory: () => MockClient((_) async => okResponse()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('API 方案'));
    await tester.pumpAndSettle();

    expect(find.byType(ApiConfigScreen), findsOneWidget);
    expect(find.byKey(Key('api-config-card-test-${saved.id}')), findsOneWidget);
  });
}
