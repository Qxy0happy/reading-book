import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'installed_app_info.dart';
import 'update_config.dart';
import 'update_errors.dart';
import 'update_installer.dart';
import 'update_launcher.dart';
import 'update_manifest.dart';
import 'update_service.dart';

// Named parameters cannot start with an underscore, so the suggested
// initializing formals would expose private parameter names.
// ignore_for_file: prefer_initializing_formals

enum UpdateStatus {
  idle,
  checking,
  upToDate,
  installedNewer,
  available,
  needsPermission,
  downloading,
  downloaded,
  installing,
  error,
}

class UpdateController extends ChangeNotifier {
  UpdateController({
    required UpdateService service,
    required UpdateInstaller installer,
    required UpdateLauncher launcher,
    required InstalledAppInfoProvider infoProvider,
  }) : _service = service,
       _installer = installer,
       _launcher = launcher,
       _infoProvider = infoProvider;

  final UpdateService _service;
  final UpdateInstaller _installer;
  final UpdateLauncher _launcher;
  final InstalledAppInfoProvider _infoProvider;

  UpdateStatus _status = UpdateStatus.idle;
  UpdateManifest? _manifest;
  File? _downloadedFile;
  InstalledAppInfo? _installed;
  String? _errorMessage;
  String? _notice;
  double _progress = 0;
  CancelToken? _cancelToken;
  bool _permissionForInstall = false;
  bool _disposed = false;

  UpdateStatus get status => _status;
  UpdateManifest? get manifest => _manifest;
  double get progress => _progress;
  String? get errorMessage => _errorMessage;
  String? get notice => _notice;
  InstalledAppInfo? get installed => _installed;
  bool get permissionForInstall => _permissionForInstall;

  String get installedVersionLabel {
    final installed = _installed;
    if (installed == null) return '未知';
    if (installed.versionCode > 0) {
      return '${installed.versionName} (${installed.versionCode})';
    }
    return installed.versionName;
  }

  String get availableVersionLabel {
    final manifest = _manifest;
    if (manifest == null) return '';
    return '${manifest.versionName} (${manifest.versionCode})';
  }

  String get availableSizeLabel {
    final manifest = _manifest;
    if (manifest == null) return '';
    return _formatBytes(manifest.size);
  }

  String get progressLabel => '${(_progress * 100).round()}%';

  Future<void> initialize() async {
    await _loadInstalled();
    _notify();
  }

  Future<void> check() async {
    if (_status == UpdateStatus.checking ||
        _status == UpdateStatus.downloading ||
        _status == UpdateStatus.installing) {
      return;
    }
    _status = UpdateStatus.checking;
    _errorMessage = null;
    _notice = null;
    _manifest = null;
    _downloadedFile = null;
    _progress = 0;
    _notify();

    try {
      if (_installed == null) {
        await _loadInstalled();
      }
      final installed = _installed;
      if (installed == null) {
        throw const UpdateException('无法读取当前应用版本');
      }

      final manifest = await _service.fetchManifest();
      final abis = await _installer.supportedAbis();
      if (abis.isNotEmpty && !abis.contains(manifest.abi)) {
        throw UpdateException('此更新包不支持当前设备（需要 ${manifest.abi}）');
      }

      if (manifest.versionCode > installed.versionCode) {
        _manifest = manifest;
        final file = await _service.targetFile(manifest);
        if (await file.exists()) {
          try {
            await _service.verify(file, manifest);
            _downloadedFile = file;
            _status = UpdateStatus.downloaded;
          } catch (_) {
            await _deleteQuietly(file);
            _status = UpdateStatus.available;
          }
        } else {
          _status = UpdateStatus.available;
        }
      } else if (manifest.versionCode == installed.versionCode) {
        _status = UpdateStatus.upToDate;
      } else {
        _status = UpdateStatus.installedNewer;
      }
    } on UpdateException catch (error) {
      _errorMessage = error.message;
      _status = UpdateStatus.error;
    } catch (error) {
      _errorMessage = '检查更新失败：$error';
      _status = UpdateStatus.error;
    }
    _notify();
  }

  Future<void> download() async {
    final manifest = _manifest;
    if (manifest == null ||
        _status == UpdateStatus.downloading ||
        _status == UpdateStatus.checking) {
      return;
    }
    _errorMessage = null;
    _notice = null;
    try {
      final allowed = await _installer.canInstall();
      if (!allowed) {
        _permissionForInstall = false;
        _status = UpdateStatus.needsPermission;
        _notify();
        return;
      }
    } on UpdateException catch (error) {
      _errorMessage = error.message;
      _status = UpdateStatus.error;
      _notify();
      return;
    } catch (error) {
      _errorMessage = '无法检查安装权限：$error';
      _status = UpdateStatus.error;
      _notify();
      return;
    }

    _status = UpdateStatus.downloading;
    _progress = 0;
    _notify();
    final token = CancelToken();
    _cancelToken = token;

    try {
      final file = await _service.download(
        manifest,
        onProgress: (received, total) {
          final value = total > 0
              ? (received / total).clamp(0.0, 1.0).toDouble()
              : 0.0;
          if ((value * 100).floor() != (_progress * 100).floor()) {
            _progress = value;
            _notify();
          }
        },
        cancelToken: token,
      );
      await _service.verify(file, manifest);
      _downloadedFile = file;
      _status = UpdateStatus.downloaded;
    } on DownloadCancelled {
      _status = UpdateStatus.available;
      _notice = '下载已取消';
    } on UpdateException catch (error) {
      _errorMessage = error.message;
      _status = UpdateStatus.available;
    } catch (error) {
      _errorMessage = '下载失败：$error';
      _status = UpdateStatus.available;
    } finally {
      _cancelToken = null;
    }
    _notify();
  }

  void cancelDownload() {
    _cancelToken?.cancel();
  }

  Future<void> install() async {
    final file = _downloadedFile;
    final manifest = _manifest;
    final installed = _installed;
    if (file == null || manifest == null || installed == null) {
      return;
    }
    _errorMessage = null;
    _notice = null;
    try {
      final allowed = await _installer.canInstall();
      if (!allowed) {
        _permissionForInstall = true;
        _status = UpdateStatus.needsPermission;
        _notify();
        return;
      }
      final info = await _installer.inspect(file);
      if (info.packageName != installed.packageName) {
        throw const UpdateException('安装包不属于本应用');
      }
      if (!info.signatureMatches) {
        throw const UpdateException('安装包签名与当前应用不一致，需卸载后重装');
      }
      if (info.versionCode != manifest.versionCode) {
        throw const UpdateException('安装包版本与更新清单不一致');
      }
      if (info.versionCode <= installed.versionCode) {
        throw const UpdateException('安装包版本不高于已安装版本');
      }
      _status = UpdateStatus.installing;
      _notify();
      await _installer.install(file);
      _status = UpdateStatus.downloaded;
      _notice = '已打开系统安装器；如取消安装，可再次点击安装';
    } on UpdateException catch (error) {
      _errorMessage = error.message;
      _status = UpdateStatus.downloaded;
    } catch (error) {
      _errorMessage = '安装失败：$error';
      _status = UpdateStatus.downloaded;
    }
    _notify();
  }

  Future<void> retryAfterPermission() async {
    if (_permissionForInstall) {
      await install();
    } else {
      await download();
    }
  }

  Future<void> openInstallSettings() async {
    try {
      await _installer.openSettings();
    } on UpdateException catch (error) {
      _errorMessage = error.message;
      _notify();
    }
  }

  Future<void> openReleasePage() async {
    final url = _manifest?.releaseUrl ?? Uri.parse(updateFallbackUrl);
    await _open(url);
  }

  Future<void> openFallbackPage() async {
    await _open(Uri.parse(updateFallbackUrl));
  }

  Future<void> _open(Uri url) async {
    try {
      await _launcher.open(url);
    } on UpdateException catch (error) {
      _errorMessage = error.message;
      _notify();
    }
  }

  Future<void> _loadInstalled() async {
    try {
      _installed = await _infoProvider.load();
    } catch (error) {
      _errorMessage = '无法读取当前应用版本：$error';
    }
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    final mb = kb / 1024;
    return '${mb.toStringAsFixed(1)} MB';
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelToken?.cancel();
    _service.dispose();
    super.dispose();
  }
}
