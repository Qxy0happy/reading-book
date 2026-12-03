import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readingbook/domain/models.dart';
import 'package:readingbook/shared/theme.dart';
import 'package:readingbook/update/update_controller.dart';
import 'package:readingbook/update/update_errors.dart';
import 'package:readingbook/update/update_section.dart';

import 'update_fakes.dart';

void main() {
  late Directory directory;
  late FakeUpdateService service;
  late FakeUpdateInstaller installer;
  late UpdateController controller;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('readingbook_section_');
    service = FakeUpdateService(directory);
    installer = FakeUpdateInstaller();
    controller = UpdateController(
      service: service,
      installer: installer,
      launcher: FakeUpdateLauncher(),
      infoProvider: FakeInstalledAppInfoProvider(),
    );
    await controller.initialize();
  });

  tearDown(() async {
    controller.dispose();
    await directory.delete(recursive: true);
  });

  Future<void> pumpSection(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(ReaderTheme.paper),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: UpdateSection(controller: controller),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('初始状态显示已安装版本与检查按钮', (tester) async {
    await pumpSection(tester);

    expect(find.byKey(const Key('update-installed-version')), findsOneWidget);
    expect(find.textContaining('0.2.0 (2005)'), findsOneWidget);
    expect(find.text('检查更新'), findsOneWidget);
  });

  testWidgets('发现新版本后显示下载按钮', (tester) async {
    service.manifest = fakeManifest();
    await tester.runAsync(() async {
      await controller.check();
    });
    await pumpSection(tester);

    expect(find.textContaining('发现新版本 0.3.0 (2006)'), findsOneWidget);
    expect(find.byKey(const Key('update-download')), findsOneWidget);
    expect(find.byKey(const Key('update-open-release')), findsOneWidget);
  });

  testWidgets('缺少安装权限时显示系统设置入口', (tester) async {
    service.manifest = fakeManifest();
    await tester.runAsync(() async {
      await controller.check();
      installer.canInstallValue = false;
      await controller.download();
    });
    await pumpSection(tester);

    expect(find.byKey(const Key('update-open-settings')), findsOneWidget);
    expect(find.text('需要允许安装未知应用'), findsOneWidget);
  });

  testWidgets('下载完成后显示安装按钮', (tester) async {
    service.manifest = fakeManifest();
    await tester.runAsync(() async {
      await controller.check();
      await controller.download();
    });
    await pumpSection(tester);

    expect(find.byKey(const Key('update-install')), findsOneWidget);
    expect(find.text('安装包已下载并通过校验。'), findsOneWidget);
  });

  testWidgets('检查失败显示错误、重试与浏览器兜底', (tester) async {
    service.fetchError = const UpdateException('网络不通');
    await tester.runAsync(() async {
      await controller.check();
    });
    await pumpSection(tester);

    expect(find.byKey(const Key('update-error')), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
    expect(find.byKey(const Key('update-open-fallback')), findsOneWidget);
  });
}
