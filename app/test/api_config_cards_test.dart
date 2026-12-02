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

  Future<AiConfig> saveConfig({
    required String name,
    required String baseUrl,
    required String model,
    required String key,
    ThinkingEffort thinkingEffort = ThinkingEffort.defaultEffort,
  }) => repository.saveConfig(
    AiConfigInput(
      name: name,
      baseUrl: baseUrl,
      model: model,
      apiKey: key,
      thinkingEffort: thinkingEffort,
    ),
  );

  Future<void> pumpScreen(WidgetTester tester, {AiGateway? gateway}) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(ReaderTheme.paper),
        home: ApiConfigScreen(repository: repository, gateway: gateway),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> deleteConfig(WidgetTester tester, AiConfig config) async {
    await tester.tap(find.byKey(Key('api-config-delete-${config.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('api-config-confirm-delete')));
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

  testWidgets('卡片列表显示名称、主机、模型、思考强度与当前标识', (tester) async {
    final first = await saveConfig(
      name: 'DeepSeek',
      baseUrl: 'https://first.example.com',
      model: 'model-first',
      key: 'sk-first',
      thinkingEffort: ThinkingEffort.low,
    );
    final second = await saveConfig(
      name: 'OpenAI',
      baseUrl: 'https://second.example.com',
      model: 'model-second',
      key: 'sk-second',
      thinkingEffort: ThinkingEffort.high,
    );

    await pumpScreen(tester);

    expect(find.text('DeepSeek'), findsOneWidget);
    expect(find.text('OpenAI'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(Key('api-config-card-host-${first.id}')))
          .data,
      'first.example.com',
    );
    expect(
      tester
          .widget<Text>(find.byKey(Key('api-config-card-model-${second.id}')))
          .data,
      contains('model-second'),
    );
    expect(
      tester
          .widget<Text>(find.byKey(Key('api-config-card-effort-${first.id}')))
          .data,
      contains('低'),
    );
    expect(
      tester
          .widget<Text>(find.byKey(Key('api-config-card-effort-${second.id}')))
          .data,
      contains('高'),
    );
    expect(
      find.byKey(Key('api-config-card-active-${first.id}')),
      findsOneWidget,
    );
    expect(
      find.byKey(Key('api-config-card-active-${second.id}')),
      findsNothing,
    );
  });

  testWidgets('点击卡片切换当前方案，并在仓库重开后保持', (tester) async {
    final first = await saveConfig(
      name: 'DeepSeek',
      baseUrl: 'https://first.example.com',
      model: 'model-first',
      key: 'sk-first',
    );
    final second = await saveConfig(
      name: 'OpenAI',
      baseUrl: 'https://second.example.com',
      model: 'model-second',
      key: 'sk-second',
    );

    await pumpScreen(tester);
    await tester.tap(find.byKey(Key('api-config-card-${second.id}')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(Key('api-config-card-active-${second.id}')),
      findsOneWidget,
    );
    expect(find.byKey(Key('api-config-card-active-${first.id}')), findsNothing);
    expect((await repository.getActiveConfig())?.id, second.id);

    final reopened = DriftAiConfigRepository(db, secrets);
    expect((await reopened.getActiveConfig())?.id, second.id);
    expect((await reopened.loadActive())?.apiKey, 'sk-second');
  });

  testWidgets('删除当前方案自动选中剩余第一项，删完回到未配置状态', (tester) async {
    final first = await saveConfig(
      name: 'First',
      baseUrl: 'https://first.example.com',
      model: 'model-first',
      key: 'sk-first',
    );
    final second = await saveConfig(
      name: 'Second',
      baseUrl: 'https://second.example.com',
      model: 'model-second',
      key: 'sk-second',
    );
    final third = await saveConfig(
      name: 'Third',
      baseUrl: 'https://third.example.com',
      model: 'model-third',
      key: 'sk-third',
    );

    await pumpScreen(tester);
    await deleteConfig(tester, first);

    expect((await repository.getActiveConfig())?.id, second.id);
    expect(
      find.byKey(Key('api-config-card-active-${second.id}')),
      findsOneWidget,
    );
    expect(find.byKey(Key('api-config-card-${first.id}')), findsNothing);

    await deleteConfig(tester, second);

    expect((await repository.getActiveConfig())?.id, third.id);
    expect(
      find.byKey(Key('api-config-card-active-${third.id}')),
      findsOneWidget,
    );

    await deleteConfig(tester, third);

    expect(await repository.listConfigs(), isEmpty);
    expect(await repository.getActiveConfig(), isNull);
    expect(find.byKey(const Key('api-config-empty')), findsOneWidget);
    expect(find.byKey(const Key('api-config-add')), findsOneWidget);
  });

  testWidgets('每张卡片测试连接使用该方案的值与已保存 Key', (tester) async {
    final first = await saveConfig(
      name: 'First',
      baseUrl: 'https://first.example.com',
      model: 'model-first',
      key: 'sk-first',
    );
    final second = await saveConfig(
      name: 'Second',
      baseUrl: 'https://second.example.com',
      model: 'model-second',
      key: 'sk-second',
      thinkingEffort: ThinkingEffort.high,
    );

    late http.Request captured;
    final gateway = AiGateway(
      clientFactory: () => MockClient((request) async {
        captured = request;
        return okResponse();
      }),
    );
    await pumpScreen(tester, gateway: gateway);

    await tester.tap(find.byKey(Key('api-config-card-test-${second.id}')));
    await tester.pumpAndSettle();

    expect(captured.url.host, 'second.example.com');
    expect(captured.headers['authorization'], 'Bearer sk-second');
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(body['model'], 'model-second');
    expect(body['reasoning_effort'], 'high');
    expect(
      tester
          .widget<Text>(
            find.byKey(Key('api-config-card-test-result-${second.id}')),
          )
          .data,
      '连接成功',
    );
    expect(
      find.byKey(Key('api-config-card-test-result-${first.id}')),
      findsNothing,
    );
  });
}
