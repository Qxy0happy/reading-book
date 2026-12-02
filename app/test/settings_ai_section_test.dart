import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
  late DriftAiConfigRepository repository;
  late FakeProgressRepository progressRepository;
  late SettingsController settingsController;

  setUp(() async {
    db = ProgressDatabase(NativeDatabase.memory());
    repository = DriftAiConfigRepository(db, InMemorySecretStore());
    progressRepository = FakeProgressRepository();
    settingsController = SettingsController(progressRepository);
    await settingsController.load();
  });

  tearDown(() async {
    settingsController.dispose();
    await progressRepository.dispose();
    await db.close();
  });

  Future<void> pumpSettings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(ReaderTheme.paper),
        home: SettingsScreen(
          controller: settingsController,
          aiConfigRepository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('设置页显示 AI 释义说明并可进入 API 方案', (tester) async {
    await pumpSettings(tester);

    expect(find.text('AI 释义'), findsOneWidget);
    expect(find.textContaining('API Key 仅保存在系统安全存储中'), findsOneWidget);
    expect(find.text('API 方案'), findsOneWidget);

    await tester.tap(find.text('API 方案'));
    await tester.pumpAndSettle();

    expect(find.byType(ApiConfigScreen), findsOneWidget);
    expect(find.byKey(const Key('api-config-add')), findsOneWidget);
  });

  testWidgets('未提供 AI 仓库时隐藏 AI 释义区', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(ReaderTheme.paper),
        home: SettingsScreen(controller: settingsController),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AI 释义'), findsNothing);
    expect(find.text('API 方案'), findsNothing);
  });
}
