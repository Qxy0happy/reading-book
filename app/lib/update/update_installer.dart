import 'dart:io';

import 'package:flutter/services.dart';

import 'update_config.dart';
import 'update_errors.dart';

class ApkInfo {
  const ApkInfo({
    required this.packageName,
    required this.versionCode,
    required this.signatureMatches,
  });

  final String packageName;
  final int versionCode;
  final bool signatureMatches;
}

abstract class UpdateInstaller {
  Future<bool> canInstall();

  Future<void> openSettings();

  Future<List<String>> supportedAbis();

  Future<ApkInfo> inspect(File file);

  Future<void> install(File file);
}

class MethodChannelUpdateInstaller implements UpdateInstaller {
  static const MethodChannel _channel = MethodChannel(updateChannelName);

  @override
  Future<bool> canInstall() async {
    try {
      return await _channel.invokeMethod<bool>('canInstallPackages') ?? false;
    } on PlatformException catch (error) {
      throw UpdateException(error.message ?? '无法检查安装权限', cause: error);
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await _channel.invokeMethod<dynamic>('openInstallSettings');
    } on PlatformException catch (error) {
      throw UpdateException(error.message ?? '无法打开安装设置', cause: error);
    }
  }

  @override
  Future<List<String>> supportedAbis() async {
    try {
      return await _channel.invokeListMethod<String>('supportedAbis') ??
          const [];
    } on PlatformException {
      return const [];
    }
  }

  @override
  Future<ApkInfo> inspect(File file) async {
    try {
      final result = await _channel.invokeMethod<Object?>('inspectApk', {
        'path': file.path,
      });
      if (result is! Map) {
        throw const UpdateException('无法读取安装包信息');
      }
      final versionCode = result['versionCode'];
      return ApkInfo(
        packageName: result['packageName'] as String? ?? '',
        versionCode: versionCode is int ? versionCode : 0,
        signatureMatches: result['signatureMatches'] as bool? ?? false,
      );
    } on PlatformException catch (error) {
      throw UpdateException(error.message ?? '无法检查安装包', cause: error);
    }
  }

  @override
  Future<void> install(File file) async {
    try {
      await _channel.invokeMethod<dynamic>('installApk', {'path': file.path});
    } on PlatformException catch (error) {
      throw UpdateException(error.message ?? '无法打开系统安装器', cause: error);
    }
  }
}
