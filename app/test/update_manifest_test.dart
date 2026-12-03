import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/update/update_errors.dart';
import 'package:readingbook/update/update_manifest.dart';

Map<String, dynamic> _validJson() {
  return {
    'schema': 1,
    'versionCode': 2006,
    'versionName': '0.3.0',
    'abi': 'arm64-v8a',
    'apkUrl':
        'https://github.com/Qxy0happy/reading-book/releases/download/'
        'v0.3.0/reading-book-android-arm64-v8a.apk',
    'sha256': 'A'.padRight(64, 'A'),
    'size': 35592887,
    'releaseUrl':
        'https://github.com/Qxy0happy/reading-book/releases/tag/v0.3.0',
  };
}

void main() {
  test('解析有效清单并规范化 SHA-256', () {
    final manifest = UpdateManifest.fromJson(_validJson());

    expect(manifest.schema, 1);
    expect(manifest.versionCode, 2006);
    expect(manifest.versionName, '0.3.0');
    expect(manifest.abi, 'arm64-v8a');
    expect(manifest.sha256, 'a'.padRight(64, 'a'));
    expect(manifest.size, 35592887);
    expect(manifest.apkUrl.host, 'github.com');
    expect(manifest.releaseUrl.path, endsWith('/releases/tag/v0.3.0'));
  });

  test('拒绝未知 schema', () {
    final json = _validJson()..['schema'] = 2;

    expect(
      () => UpdateManifest.fromJson(json),
      throwsA(isA<UpdateException>()),
    );
  });

  test('拒绝非 GitHub 安装包地址', () {
    final json = _validJson()
      ..['apkUrl'] = 'https://example.com/reading-book.apk';

    expect(
      () => UpdateManifest.fromJson(json),
      throwsA(isA<UpdateException>()),
    );
  });

  test('拒绝无效 SHA-256', () {
    final json = _validJson()..['sha256'] = 'abc';

    expect(
      () => UpdateManifest.fromJson(json),
      throwsA(isA<UpdateException>()),
    );
  });

  test('拒绝过大的安装包', () {
    final json = _validJson()..['size'] = 500 * 1024 * 1024;

    expect(
      () => UpdateManifest.fromJson(json),
      throwsA(isA<UpdateException>()),
    );
  });
}
