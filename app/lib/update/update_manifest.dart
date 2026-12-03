import 'update_errors.dart';

class UpdateManifest {
  const UpdateManifest({
    required this.schema,
    required this.versionCode,
    required this.versionName,
    required this.abi,
    required this.apkUrl,
    required this.sha256,
    required this.size,
    required this.releaseUrl,
  });

  final int schema;
  final int versionCode;
  final String versionName;
  final String abi;
  final Uri apkUrl;
  final String sha256;
  final int size;
  final Uri releaseUrl;

  factory UpdateManifest.fromJson(Map<String, dynamic> json) {
    final schema = _readInt(json, 'schema');
    if (schema != 1) {
      throw UpdateException('更新清单版本不支持：$schema');
    }

    final versionCode = _readInt(json, 'versionCode');
    if (versionCode <= 0) {
      throw const UpdateException('更新清单的 versionCode 无效');
    }

    final versionName = _readString(json, 'versionName');
    final abi = _readString(json, 'abi');
    final apkUrl = _readHttpsUrl(json, 'apkUrl');
    if (apkUrl.host != 'github.com' ||
        !apkUrl.path.contains('/releases/download/')) {
      throw const UpdateException('更新清单的安装包地址不受支持');
    }

    final sha256 = _readString(json, 'sha256').toLowerCase();
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(sha256)) {
      throw const UpdateException('更新清单的 SHA-256 无效');
    }

    final size = _readInt(json, 'size');
    if (size <= 0 || size > 200 * 1024 * 1024) {
      throw const UpdateException('更新清单的安装包大小无效');
    }

    final releaseUrl = _readHttpsUrl(json, 'releaseUrl');
    if (releaseUrl.host != 'github.com') {
      throw const UpdateException('更新清单的发布页地址不受支持');
    }

    return UpdateManifest(
      schema: schema,
      versionCode: versionCode,
      versionName: versionName,
      abi: abi,
      apkUrl: apkUrl,
      sha256: sha256,
      size: size,
      releaseUrl: releaseUrl,
    );
  }

  static int _readInt(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is int) return value;
    if (value is num && value == value.roundToDouble()) {
      return value.toInt();
    }
    throw UpdateException('更新清单缺少有效的 $key');
  }

  static String _readString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is String && value.isNotEmpty) return value;
    throw UpdateException('更新清单缺少有效的 $key');
  }

  static Uri _readHttpsUrl(Map<String, dynamic> json, String key) {
    final raw = _readString(json, key);
    final uri = Uri.tryParse(raw);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw UpdateException('更新清单的 $key 不是有效的 HTTPS 地址');
    }
    return uri;
  }

  @override
  String toString() =>
      'UpdateManifest($versionName/$versionCode, $abi, $size bytes)';
}
