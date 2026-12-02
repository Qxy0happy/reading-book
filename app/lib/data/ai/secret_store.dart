import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SecretStore {
  Future<void> write(String key, String value);

  Future<String?> read(String key);

  Future<void> delete(String key);
}

class SecretStoreException implements Exception {
  const SecretStoreException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

class FlutterSecureStorageSecretStore implements SecretStore {
  FlutterSecureStorageSecretStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (error) {
      throw SecretStoreException('无法访问系统安全存储', cause: error);
    }
  }

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (error) {
      throw SecretStoreException('无法访问系统安全存储', cause: error);
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (error) {
      throw SecretStoreException('无法访问系统安全存储', cause: error);
    }
  }
}
