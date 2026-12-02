import 'package:package_info_plus/package_info_plus.dart';

class InstalledAppInfo {
  const InstalledAppInfo({
    required this.packageName,
    required this.versionName,
    required this.versionCode,
  });

  final String packageName;
  final String versionName;
  final int versionCode;
}

abstract class InstalledAppInfoProvider {
  Future<InstalledAppInfo> load();
}

class PackageInfoProvider implements InstalledAppInfoProvider {
  @override
  Future<InstalledAppInfo> load() async {
    final info = await PackageInfo.fromPlatform();
    return InstalledAppInfo(
      packageName: info.packageName,
      versionName: info.version,
      versionCode: int.tryParse(info.buildNumber) ?? 0,
    );
  }
}
