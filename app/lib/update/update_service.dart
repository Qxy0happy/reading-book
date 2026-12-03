import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'update_config.dart';
import 'update_errors.dart';
import 'update_manifest.dart';

abstract class UpdateService {
  Future<UpdateManifest> fetchManifest();

  Future<File> download(
    UpdateManifest manifest, {
    required void Function(int received, int total) onProgress,
    required CancelToken cancelToken,
  });

  Future<void> verify(File file, UpdateManifest manifest);

  Future<File> targetFile(UpdateManifest manifest);

  void dispose();
}

class CancelToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  void cancel() => _cancelled = true;
}

class HttpUpdateService implements UpdateService {
  HttpUpdateService(this._client);

  final http.Client _client;

  @override
  Future<UpdateManifest> fetchManifest() async {
    try {
      final response = await _client
          .get(
            Uri.parse(updateManifestUrl),
            headers: const {
              'Cache-Control': 'no-cache',
              'User-Agent': 'readingbook-updater/1.0',
            },
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) {
        throw UpdateException('更新清单获取失败（HTTP ${response.statusCode}）');
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const UpdateException('更新清单格式不正确');
      }
      return UpdateManifest.fromJson(decoded);
    } on UpdateException {
      rethrow;
    } on TimeoutException {
      throw const UpdateException('连接 GitHub 超时，请检查网络');
    } on SocketException catch (error) {
      throw UpdateException('无法连接 GitHub，请检查网络', cause: error);
    } on http.ClientException catch (error) {
      throw UpdateException('无法连接 GitHub，请检查网络', cause: error);
    } on FormatException {
      throw const UpdateException('更新清单格式不正确');
    }
  }

  @override
  Future<File> download(
    UpdateManifest manifest, {
    required void Function(int received, int total) onProgress,
    required CancelToken cancelToken,
  }) async {
    final target = await targetFile(manifest);
    await target.parent.create(recursive: true);
    final request = http.Request('GET', manifest.apkUrl)
      ..headers['User-Agent'] = 'readingbook-updater/1.0';

    try {
      final response = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw UpdateException('安装包下载失败（HTTP ${response.statusCode}）');
      }
      final sink = target.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.stream.timeout(
          const Duration(seconds: 30),
        )) {
          if (cancelToken.isCancelled) {
            throw const DownloadCancelled();
          }
          sink.add(chunk);
          received += chunk.length;
          onProgress(received, manifest.size);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }
      if (cancelToken.isCancelled) {
        throw const DownloadCancelled();
      }
      if (received != manifest.size) {
        throw const UpdateException('安装包下载不完整，请重试');
      }
      return target;
    } on DownloadCancelled {
      await _deleteQuietly(target);
      rethrow;
    } on UpdateException {
      await _deleteQuietly(target);
      rethrow;
    } on TimeoutException {
      await _deleteQuietly(target);
      throw const UpdateException('下载超时，请检查网络后重试');
    } on SocketException catch (error) {
      await _deleteQuietly(target);
      throw UpdateException('下载失败，请检查网络', cause: error);
    } on http.ClientException catch (error) {
      await _deleteQuietly(target);
      throw UpdateException('下载失败，请检查网络', cause: error);
    } catch (error) {
      await _deleteQuietly(target);
      throw UpdateException('下载失败：$error', cause: error);
    }
  }

  @override
  Future<void> verify(File file, UpdateManifest manifest) async {
    if (!await file.exists()) {
      throw const UpdateException('安装包不存在，请重新下载');
    }
    final length = await file.length();
    if (length != manifest.size) {
      throw const UpdateException('安装包大小校验失败，请重新下载');
    }
    final digest = await sha256.bind(file.openRead()).first;
    if (digest.toString() != manifest.sha256) {
      throw const UpdateException('安装包 SHA-256 校验失败，请重新下载');
    }
  }

  @override
  Future<File> targetFile(UpdateManifest manifest) async {
    final directory = await getTemporaryDirectory();
    return File(
      '${directory.path}/updates/reading-book-${manifest.versionCode}.apk',
    );
  }

  @override
  void dispose() {
    _client.close();
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
