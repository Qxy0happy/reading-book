import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../../domain/repositories.dart';
import '../../shared/ids.dart';
import '../progress/progress_database.dart';
import 'secret_store.dart';

class AiConfigRepositoryImpl implements AiConfigRepository {
  AiConfigRepositoryImpl(this._db, this._secrets);

  final ProgressDatabase _db;
  final SecretStore _secrets;

  static String secretKeyFor(String configId) => 'readingbook.ai_key.$configId';

  @override
  Stream<List<AiConfig>> watchConfigs() => _orderedQuery().watch().map(
    (rows) => rows.map(_mapConfig).toList(growable: false),
  );

  @override
  Future<List<AiConfig>> listConfigs() async =>
      (await _orderedQuery().get()).map(_mapConfig).toList(growable: false);

  @override
  Stream<AiConfig?> watchActiveConfig() {
    return (_db.select(_db.aiConfigTable)
          ..where((table) => table.isActive.equals(true)))
        .watchSingleOrNull()
        .map((row) => row == null ? null : _mapConfig(row));
  }

  @override
  Future<AiConfig?> getActiveConfig() async {
    final row = await (_db.select(
      _db.aiConfigTable,
    )..where((table) => table.isActive.equals(true))).getSingleOrNull();
    return row == null ? null : _mapConfig(row);
  }

  @override
  Future<ActiveAiConfig?> loadActive() async {
    final config = await getActiveConfig();
    if (config == null) return null;
    final apiKey = await _secrets.read(secretKeyFor(config.id));
    if (apiKey == null || apiKey.isEmpty) return null;
    return ActiveAiConfig(config: config, apiKey: apiKey);
  }

  @override
  Future<AiConfig> saveConfig(AiConfigInput input) async {
    final name = input.name.trim();
    final baseUrl = input.baseUrl.trim();
    final model = input.model.trim();
    final key = input.apiKey?.trim();

    if (name.isEmpty) {
      throw ArgumentError('配置名称不能为空');
    }
    if (!_isHttpsUrl(baseUrl)) {
      throw ArgumentError('Base URL 必须是合法的 HTTPS 地址');
    }
    if (model.isEmpty) {
      throw ArgumentError('模型名称不能为空');
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final id = input.id;
    if (id == null) {
      if (key == null || key.isEmpty) {
        throw ArgumentError('新增方案时 API Key 不能为空');
      }
      final configId = newId();
      await _writeVerified(configId, key, cleanupOnFailure: true);
      try {
        return await _db.transaction(() async {
          final existing = await _db.select(_db.aiConfigTable).get();
          var latestCreatedAt = 0;
          for (final row in existing) {
            if (row.createdAt > latestCreatedAt) {
              latestCreatedAt = row.createdAt;
            }
          }
          final createdAt = now > latestCreatedAt ? now : latestCreatedAt + 1;
          final config = AiConfig(
            id: configId,
            name: name,
            baseUrl: baseUrl,
            model: model,
            thinkingEffort: input.thinkingEffort,
            isActive: existing.isEmpty,
            createdAt: createdAt,
            updatedAt: createdAt,
          );
          await _db.into(_db.aiConfigTable).insert(_toCompanion(config));
          return config;
        });
      } catch (error) {
        await _tryDeleteSecret(configId);
        rethrow;
      }
    }

    final existingRow = await (_db.select(
      _db.aiConfigTable,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
    if (existingRow == null) {
      throw StateError('API 方案不存在');
    }
    final existing = _mapConfig(existingRow);

    if (key != null && key.isNotEmpty) {
      final previousKey = await _secrets.read(secretKeyFor(id));
      try {
        await _writeVerified(id, key, cleanupOnFailure: false);
      } catch (error) {
        if (previousKey != null && previousKey.isNotEmpty) {
          try {
            await _secrets.write(secretKeyFor(id), previousKey);
          } catch (_) {
            // The old key could not be restored; keep the storage failure.
          }
        }
        rethrow;
      }
    }

    final updated = existing.copyWith(
      name: name,
      baseUrl: baseUrl,
      model: model,
      thinkingEffort: input.thinkingEffort,
      updatedAt: now,
    );
    await (_db.update(
      _db.aiConfigTable,
    )..where((table) => table.id.equals(id))).write(_toCompanion(updated));
    return updated;
  }

  @override
  Future<void> deleteConfig(String id) async {
    final existingRow = await (_db.select(
      _db.aiConfigTable,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
    if (existingRow == null) return;
    final existing = _mapConfig(existingRow);

    await _secrets.delete(secretKeyFor(id));

    await _db.transaction(() async {
      await (_db.delete(
        _db.aiConfigTable,
      )..where((table) => table.id.equals(id))).go();
      if (existing.isActive) {
        final remaining = await _orderedQuery().get();
        if (remaining.isNotEmpty) {
          await (_db.update(_db.aiConfigTable)
                ..where((table) => table.id.equals(remaining.first.id)))
              .write(const AiConfigTableCompanion(isActive: Value(true)));
        }
      }
    });
  }

  @override
  Future<void> setActiveConfig(String id) async {
    final existing = await (_db.select(
      _db.aiConfigTable,
    )..where((table) => table.id.equals(id))).getSingleOrNull();
    if (existing == null) {
      throw ArgumentError.value(id, 'id', 'API 方案不存在');
    }
    await _db.transaction(() async {
      await _db
          .update(_db.aiConfigTable)
          .write(const AiConfigTableCompanion(isActive: Value(false)));
      await (_db.update(_db.aiConfigTable)
            ..where((table) => table.id.equals(id)))
          .write(const AiConfigTableCompanion(isActive: Value(true)));
    });
  }

  @override
  Future<String?> readApiKey(String configId) =>
      _secrets.read(secretKeyFor(configId));

  Selectable<AiConfigRow> _orderedQuery() {
    return _db.select(_db.aiConfigTable)..orderBy([
      (table) => OrderingTerm.asc(table.createdAt),
      (table) => OrderingTerm.asc(table.id),
    ]);
  }

  Future<void> _writeVerified(
    String id,
    String key, {
    required bool cleanupOnFailure,
  }) async {
    final secretKey = secretKeyFor(id);
    Future<void> cleanup() async {
      if (cleanupOnFailure) await _tryDeleteSecret(id);
    }

    try {
      await _secrets.write(secretKey, key);
      final readBack = await _secrets.read(secretKey);
      if (readBack != key) {
        await cleanup();
        throw const SecretStoreException('无法写入系统安全存储');
      }
    } on SecretStoreException {
      await cleanup();
      rethrow;
    } catch (error) {
      await cleanup();
      throw SecretStoreException('无法写入系统安全存储', cause: error);
    }
  }

  Future<void> _tryDeleteSecret(String id) async {
    try {
      await _secrets.delete(secretKeyFor(id));
    } catch (_) {
      // Best effort cleanup after a failed write.
    }
  }

  bool _isHttpsUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null &&
        uri.scheme.toLowerCase() == 'https' &&
        uri.host.isNotEmpty;
  }

  AiConfig _mapConfig(AiConfigRow row) => AiConfig(
    id: row.id,
    name: row.name,
    baseUrl: row.baseUrl,
    model: row.model,
    thinkingEffort: ThinkingEffortWire.fromWire(row.thinkingEffort),
    isActive: row.isActive,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );

  AiConfigTableCompanion _toCompanion(AiConfig config) =>
      AiConfigTableCompanion.insert(
        id: config.id,
        name: config.name,
        baseUrl: config.baseUrl,
        model: config.model,
        thinkingEffort: Value(config.thinkingEffort.wireName),
        isActive: Value(config.isActive),
        createdAt: config.createdAt,
        updatedAt: config.updatedAt,
      );
}
