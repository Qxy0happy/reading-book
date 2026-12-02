import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/update/update_controller.dart';
import 'package:readingbook/update/update_errors.dart';
import 'package:readingbook/update/update_installer.dart';

import 'update_fakes.dart';

void main() {
  late Directory directory;
  late FakeUpdateService service;
  late FakeUpdateInstaller installer;
  late FakeUpdateLauncher launcher;
  late FakeInstalledAppInfoProvider infoProvider;
  late UpdateController controller;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('readingbook_update_');
    service = FakeUpdateService(directory);
    installer = FakeUpdateInstaller();
    launcher = FakeUpdateLauncher();
    infoProvider = FakeInstalledAppInfoProvider();
    controller = UpdateController(
      service: service,
      installer: installer,
      launcher: launcher,
      infoProvider: infoProvider,
    );
    await controller.initialize();
  });

  tearDown(() async {
    controller.dispose();
    await directory.delete(recursive: true);
  });

  test('更高 versionCode 进入 available', () async {
    service.manifest = fakeManifest();

    await controller.check();

    expect(controller.status, UpdateStatus.available);
    expect(controller.availableVersionLabel, '0.3.0 (2006)');
  });

  test('相同 versionCode 进入 upToDate', () async {
    service.manifest = fakeManifest(versionCode: 2005);

    await controller.check();

    expect(controller.status, UpdateStatus.upToDate);
  });

  test('更低 versionCode 进入 installedNewer', () async {
    service.manifest = fakeManifest(versionCode: 2004);

    await controller.check();

    expect(controller.status, UpdateStatus.installedNewer);
  });

  test('无安装权限时下载进入 needsPermission，授权后重试成功', () async {
    service.manifest = fakeManifest();
    await controller.check();
    installer.canInstallValue = false;

    await controller.download();

    expect(controller.status, UpdateStatus.needsPermission);
    expect(service.downloadCalls, 0);

    installer.canInstallValue = true;
    await controller.retryAfterPermission();

    expect(controller.status, UpdateStatus.downloaded);
    expect(service.downloadCalls, 1);
    expect(service.verifyCalls, 1);
  });

  test('取消下载回到 available', () async {
    service.manifest = fakeManifest();
    await controller.check();
    service.cancelOnDownload = true;

    await controller.download();

    expect(controller.status, UpdateStatus.available);
    expect(controller.notice, '下载已取消');
  });

  test('签名不一致阻止安装', () async {
    service.manifest = fakeManifest();
    await controller.check();
    await controller.download();
    installer.apkInfo = const ApkInfo(
      packageName: 'com.qxyhappy.readingbook',
      versionCode: 2006,
      signatureMatches: false,
    );

    await controller.install();

    expect(controller.status, UpdateStatus.downloaded);
    expect(controller.errorMessage, contains('签名'));
    expect(installer.installCalls, 0);
  });

  test('安装包版本与清单不一致时阻止安装', () async {
    service.manifest = fakeManifest();
    await controller.check();
    await controller.download();
    installer.apkInfo = const ApkInfo(
      packageName: 'com.qxyhappy.readingbook',
      versionCode: 2007,
      signatureMatches: true,
    );

    await controller.install();

    expect(controller.errorMessage, contains('版本与更新清单不一致'));
    expect(installer.installCalls, 0);
  });

  test('安装成功打开系统安装器', () async {
    service.manifest = fakeManifest();
    await controller.check();
    await controller.download();

    await controller.install();

    expect(installer.installCalls, 1);
    expect(controller.status, UpdateStatus.downloaded);
    expect(controller.notice, contains('安装器'));
  });

  test('安装权限缺失时先引导授权', () async {
    service.manifest = fakeManifest();
    await controller.check();
    await controller.download();
    installer.canInstallValue = false;

    await controller.install();

    expect(controller.status, UpdateStatus.needsPermission);
    expect(controller.permissionForInstall, isTrue);
    expect(installer.installCalls, 0);

    installer.canInstallValue = true;
    await controller.retryAfterPermission();

    expect(installer.installCalls, 1);
  });

  test('清单获取失败进入 error', () async {
    service.fetchError = const UpdateException('网络不通');

    await controller.check();

    expect(controller.status, UpdateStatus.error);
    expect(controller.errorMessage, '网络不通');
  });

  test('已有的已校验安装包直接进入 downloaded', () async {
    service.manifest = fakeManifest();
    final file = await service.targetFile(service.manifest!);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(const [1]);

    await controller.check();

    expect(controller.status, UpdateStatus.downloaded);
    expect(service.downloadCalls, 0);
    expect(service.verifyCalls, 1);
  });
}
