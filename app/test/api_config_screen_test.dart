import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(ReaderTheme.paper),
        home: ApiConfigScreen(repository: repository),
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

  Future<void> tapSave(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('api-config-save')));
    await tester.tap(find.byKey(const Key('api-config-save')));
    await tester.pumpAndSettle();
  }

  testWidgets('Base URL 下展示 DeepSeek、OpenAI 与 Gemini 兼容示例', (tester) async {
    await pumpScreen(tester);
    await openAddForm(tester);

    final examples = tester.widget<Text>(
      find.byKey(const Key('api-config-base-url-examples')),
    );
    expect(examples.data, contains('DeepSeek：https://api.deepseek.com'));
    expect(examples.data, contains('OpenAI：https://api.openai.com/v1'));
    expect(
      examples.data,
      contains(
        'Gemini 兼容：'
        'https://generativelanguage.googleapis.com/v1beta/openai',
      ),
    );
  });

  testWidgets('新增方案保存后回到卡片列表且不显示 Key 明文', (tester) async {
    await pumpScreen(tester);
    await openAddForm(tester);

    final keyField = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('api-config-key')),
        matching: find.byType(TextField),
      ),
    );
    expect(keyField.obscureText, isFalse);
    expect(keyField.keyboardType, TextInputType.text);
    // 关闭建议会让引擎下发 VISIBLE_PASSWORD（含密码位），必须保持开启，
    // 否则 Honor 安全输入法会接管并禁用粘贴。
    expect(keyField.enableSuggestions, isTrue);
    expect(keyField.autocorrect, isFalse);
    expect(keyField.controller?.text, isEmpty);

    await fillForm(tester);
    await tapSave(tester);

    final configs = await repository.listConfigs();
    expect(configs, hasLength(1));
    expect(configs.single.isActive, isTrue);
    expect(await repository.readApiKey(configs.single.id), 'sk-test');
    expect(
      find.byKey(Key('api-config-card-${configs.single.id}')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('api-config-key')), findsNothing);
    expect(find.text('sk-test'), findsNothing);
  });

  testWidgets('空名称、非 HTTPS、空模型与新增空 Key 原位报错', (tester) async {
    await pumpScreen(tester);
    await openAddForm(tester);
    await tapSave(tester);

    expect(find.text('配置名称不能为空'), findsOneWidget);
    expect(find.text('请输入合法的 HTTPS URL'), findsOneWidget);
    expect(find.text('模型名称不能为空'), findsOneWidget);
    expect(find.text('新增方案时 API Key 不能为空'), findsOneWidget);
    expect(await repository.listConfigs(), isEmpty);
  });

  testWidgets('HTTP Base URL 无法保存', (tester) async {
    await pumpScreen(tester);
    await openAddForm(tester);
    await fillForm(tester, baseUrl: 'http://api.deepseek.com');
    await tapSave(tester);

    expect(find.text('请输入合法的 HTTPS URL'), findsOneWidget);
    expect(await repository.listConfigs(), isEmpty);
  });

  testWidgets('安全存储不可用时保存被阻止并提示原因', (tester) async {
    secrets.failWrites = true;
    await pumpScreen(tester);
    await openAddForm(tester);
    await fillForm(tester);
    await tapSave(tester);

    expect(find.textContaining('无法访问系统安全存储'), findsOneWidget);
    expect(find.byKey(const Key('api-config-error')), findsOneWidget);
    expect(await repository.listConfigs(), isEmpty);
  });

  testWidgets('编辑时留空 Key 保留原 Key', (tester) async {
    final saved = await repository.saveConfig(
      const AiConfigInput(
        name: 'DeepSeek',
        baseUrl: 'https://api.deepseek.com',
        model: 'deepseek-chat',
        apiKey: 'sk-original',
      ),
    );
    await pumpScreen(tester);

    await tester.tap(find.byKey(Key('api-config-edit-${saved.id}')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const Key('api-config-name')),
              matching: find.byType(TextField),
            ),
          )
          .controller
          ?.text,
      'DeepSeek',
    );

    await tester.enterText(
      find.byKey(const Key('api-config-name')),
      'DeepSeek 2',
    );
    await tapSave(tester);

    final configs = await repository.listConfigs();
    expect(configs.single.name, 'DeepSeek 2');
    expect(await repository.readApiKey(saved.id), 'sk-original');
    expect(find.byKey(Key('api-config-card-name-${saved.id}')), findsOneWidget);
  });

  testWidgets('删除唯一方案后回到未配置状态', (tester) async {
    final saved = await repository.saveConfig(
      const AiConfigInput(
        name: 'DeepSeek',
        baseUrl: 'https://api.deepseek.com',
        model: 'deepseek-chat',
        apiKey: 'sk-test',
      ),
    );
    await pumpScreen(tester);

    await tester.tap(find.byKey(Key('api-config-delete-${saved.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('api-config-confirm-delete')));
    await tester.pumpAndSettle();

    expect(await repository.listConfigs(), isEmpty);
    expect(find.byKey(Key('api-config-card-${saved.id}')), findsNothing);
    expect(find.byKey(const Key('api-config-empty')), findsOneWidget);
    expect(find.byKey(const Key('api-config-add')), findsOneWidget);
  });
}
