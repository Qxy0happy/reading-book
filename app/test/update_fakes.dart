import 'dart:io';

import 'package:readingbook/update/installed_app_info.dart';
import 'package:readingbook/update/update_errors.dart';
import 'package:readingbook/update/update_installer.dart';
import 'package:readingbook/update/update_launcher.dart';
import 'package:readingbook/update/update_manifest.dart';
import 'package:readingbook/update/update_service.dart';

UpdateManifest fakeManifest({
  int versionCode = 2006,
  String? sha256,
  int size = 35592887,
}) {
  return UpdateManifest(
    schema: 1,
    versionCode: versionCode,
    versionName: '0.3.0',
    abi: 'arm64-v8a',
    apkUrl: Uri.parse(
      'https://github.com/Qxy0happy/reading-book/releases/download/'
      'v0.3.0/reading-book-android-arm64-v8a.apk',
    ),
    sha256: sha256 ?? 'a'.padRight(64, 'a'),
    size: size,
    releaseUrl: Uri.parse(
      'https://github.com/Qxy0happy/reading-book/releases/tag/v0.3.0',
    ),
  );
}

class FakeUpdateService implements UpdateService {
  FakeUpdateService(this.directory);

  final Directory directory;
  UpdateManifest? manifest;
  UpdateException? fetchError;
  UpdateException? downloadError;
  UpdateException? verifyError;
  bool cancelOnDownload = false;
  int downloadCalls = 0;
  int verifyCalls = 0;
  bool disposed = false;

  @override
  Future<UpdateManifest> fetchManifest() async {
    final error = fetchError;
    if (error != null) throw error;
    return manifest ?? fakeManifest();
  }

  @override
  Future<File> download(
    UpdateManifest manifest, {
    required void Function(int received, int total) onProgress,
    required CancelToken cancelToken,
  }) async {
    downloadCalls++;
    final error = downloadError;
    if (error != null) throw error;
    if (cancelOnDownload) {
      cancelToken.cancel();
      throw const DownloadCancelled();
    }
    final file = await targetFile(manifest);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(const [1, 2, 3]);
    onProgress(manifest.size, manifest.size);
    return file;
  }

  @override
  Future<void> verify(File file, UpdateManifest manifest) async {
    verifyCalls++;
    final error = verifyError;
    if (error != null) throw error;
  }

  @override
  Future<File> targetFile(UpdateManifest manifest) async {
    return File('${directory.path}/reading-book-${manifest.versionCode}.apk');
  }

  @override
  void dispose() {
    disposed = true;
  }
}

class FakeUpdateInstaller implements UpdateInstaller {
  bool canInstallValue = true;
  int openSettingsCalls = 0;
  int installCalls = 0;
  ApkInfo apkInfo = const ApkInfo(
    packageName: 'com.qxyhappy.readingbook',
    versionCode: 2006,
    signatureMatches: true,
  );

  @override
  Future<bool> canInstall() async => canInstallValue;

  @override
  Future<void> openSettings() async {
    openSettingsCalls++;
  }

  @override
  Future<List<String>> supportedAbis() async => const ['arm64-v8a'];

  @override
  Future<ApkInfo> inspect(File file) async => apkInfo;

  @override
  Future<void> install(File file) async {
    installCalls++;
  }
}

class FakeUpdateLauncher implements UpdateLauncher {
  final List<Uri> opened = [];

  @override
  Future<void> open(Uri url) async {
    opened.add(url);
  }
}

class FakeInstalledAppInfoProvider implements InstalledAppInfoProvider {
  FakeInstalledAppInfoProvider({
    this.info = const InstalledAppInfo(
      packageName: 'com.qxyhappy.readingbook',
      versionName: '0.2.0',
      versionCode: 2005,
    ),
  });

  InstalledAppInfo info;
  Object? error;

  @override
  Future<InstalledAppInfo> load() async {
    final failure = error;
    if (failure != null) throw failure;
    return info;
  }
}
