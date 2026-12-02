import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:readingbook/update/update_errors.dart';
import 'package:readingbook/update/update_service.dart';

import 'update_fakes.dart';

Map<String, dynamic> _validJson() {
  return {
    'schema': 1,
    'versionCode': 2006,
    'versionName': '0.3.0',
    'abi': 'arm64-v8a',
    'apkUrl':
        'https://github.com/Qxy0happy/reading-book/releases/download/'
        'v0.3.0/reading-book-android-arm64-v8a.apk',
    'sha256': 'a'.padRight(64, 'a'),
    'size': 35592887,
    'releaseUrl':
        'https://github.com/Qxy0happy/reading-book/releases/tag/v0.3.0',
  };
}

void main() {
  test('从 GitHub 清单解析可用版本', () async {
    final service = HttpUpdateService(
      MockClient((request) async {
        expect(request.url.path, endsWith('/update.json'));
        return http.Response(
          jsonEncode(_validJson()),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    final manifest = await service.fetchManifest();

    expect(manifest.versionCode, 2006);
    expect(manifest.versionName, '0.3.0');
    service.dispose();
  });

  test('清单 HTTP 错误抛出 UpdateException', () async {
    final service = HttpUpdateService(
      MockClient((request) async => http.Response('missing', 404)),
    );

    await expectLater(service.fetchManifest(), throwsA(isA<UpdateException>()));
    service.dispose();
  });

  test('清单不是 JSON 时抛出 UpdateException', () async {
    final service = HttpUpdateService(
      MockClient((request) async => http.Response('not json', 200)),
    );

    await expectLater(service.fetchManifest(), throwsA(isA<UpdateException>()));
    service.dispose();
  });

  test('SHA-256 与大小校验', () async {
    final directory = await Directory.systemTemp.createTemp(
      'readingbook_verify_',
    );
    try {
      final file = File('${directory.path}/update.apk');
      final bytes = utf8.encode('hello');
      await file.writeAsBytes(bytes);
      final digest = sha256.convert(bytes).toString();
      final service = HttpUpdateService(http.Client());

      await service.verify(
        file,
        fakeManifest(sha256: digest, size: bytes.length),
      );
      await expectLater(
        service.verify(
          file,
          fakeManifest(sha256: 'b'.padRight(64, 'b'), size: bytes.length),
        ),
        throwsA(isA<UpdateException>()),
      );
      await expectLater(
        service.verify(
          file,
          fakeManifest(sha256: digest, size: bytes.length + 1),
        ),
        throwsA(isA<UpdateException>()),
      );
      service.dispose();
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
