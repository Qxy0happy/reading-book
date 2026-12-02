import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readingbook/data/ai/ai_config_repository_impl.dart';
import 'package:readingbook/data/ai/secret_store.dart';
import 'package:readingbook/data/progress/progress_database.dart';
import 'package:readingbook/domain/models.dart';

import 'fakes.dart';

AiConfigInput _input({
  String? id,
  String name = 'DeepSeek',
  String baseUrl = 'https://api.deepseek.com',
  String model = 'deepseek-chat',
  String? apiKey = 'sk-test',
  ThinkingEffort thinkingEffort = ThinkingEffort.defaultEffort,
}) => AiConfigInput(
  id: id,
  name: name,
  baseUrl: baseUrl,
  model: model,
  apiKey: apiKey,
  thinkingEffort: thinkingEffort,
);

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late ProgressDatabase db;
  late InMemorySecretStore secrets;
  late DriftAiConfigRepository repository;

  setUp(() {
    db = ProgressDatabase(NativeDatabase.memory());
    secrets = InMemorySecretStore();
    repository = DriftAiConfigRepository(db, secrets);
  });

  tearDown(() async {
    await db.close();
  });

  test('校验名称、HTTPS Base URL、模型与新增 Key', () async {
    final cases = <AiConfigInput>[
      _input(name: '  '),
      _input(baseUrl: 'http://api.deepseek.com'),
      _input(baseUrl: 'https://'),
      _input(baseUrl: 'not a url'),
      _input(model: ''),
      _input(apiKey: '   '),
      _input(apiKey: null),
    ];
    for (final input in cases) {
      await expectLater(
        repository.saveConfig(input),
        throwsA(isA<ArgumentError>()),
      );
    }
    expect(await repository.listConfigs(), isEmpty);
    expect(secrets.values, isEmpty);
  });

  test('新增方案写入安全存储并成为当前方案', () async {
    final config = await repository.saveConfig(_input());
    expect(config.id, isNotEmpty);
    expect(config.name, 'DeepSeek');
    expect(config.baseUrl, 'https://api.deepseek.com');
    expect(config.model, 'deepseek-chat');
    expect(config.thinkingEffort, ThinkingEffort.defaultEffort);
    expect(config.isActive, isTrue);
    expect(config.createdAt, greaterThan(0));
    expect(secrets.values['readingbook.ai_key.${config.id}'], 'sk-test');
    expect(await repository.readApiKey(config.id), 'sk-test');
    expect((await repository.loadActive())?.apiKey, 'sk-test');
  });

  test('API Key 不进入进度库', () async {
    final config = await repository.saveConfig(
      _input(apiKey: 'sk-super-secret'),
    );
    final rows = await db.customSelect('SELECT * FROM ai_config').get();
    expect(rows, hasLength(1));
    final values = rows.single.data.values.map((value) => '$value').join(' ');
    expect(values, isNot(contains('sk-super-secret')));
    final columns = await db.customSelect('PRAGMA table_info(ai_config)').get();
    expect(
      columns.map((row) => row.data['name']),
      isNot(contains(contains('key'))),
    );
    expect(secrets.values, contains('readingbook.ai_key.${config.id}'));
  });

  test('只有第一套方案自动成为当前方案', () async {
    final first = await repository.saveConfig(_input(name: 'First'));
    final second = await repository.saveConfig(_input(name: 'Second'));

    expect(first.isActive, isTrue);
    expect(second.isActive, isFalse);
    final configs = await repository.listConfigs();
    expect(configs.map((config) => config.name), ['First', 'Second']);
    expect((await repository.getActiveConfig())?.id, first.id);
  });

  test('编辑时留空 Key 保留原 Key，active 与 createdAt 不变', () async {
    final original = await repository.saveConfig(_input());
    final updated = await repository.saveConfig(
      _input(id: original.id, name: 'DeepSeek 2', apiKey: null),
    );

    expect(updated.id, original.id);
    expect(updated.name, 'DeepSeek 2');
    expect(updated.isActive, isTrue);
    expect(updated.createdAt, original.createdAt);
    expect(updated.updatedAt, greaterThanOrEqualTo(original.updatedAt));
    expect(await repository.readApiKey(original.id), 'sk-test');
  });

  test('编辑时空白 Key 保留原 Key，新 Key 覆盖原 Key', () async {
    final original = await repository.saveConfig(_input());
    await repository.saveConfig(_input(id: original.id, apiKey: '   '));
    expect(await repository.readApiKey(original.id), 'sk-test');

    await repository.saveConfig(_input(id: original.id, apiKey: 'sk-new'));
    expect(await repository.readApiKey(original.id), 'sk-new');
  });

  test('编辑时新 Key 写入失败保留旧配置与旧 Key', () async {
    final original = await repository.saveConfig(_input());
    secrets.failWrites = true;
    await expectLater(
      repository.saveConfig(
        _input(id: original.id, name: 'Changed', apiKey: 'sk-new'),
      ),
      throwsA(isA<SecretStoreException>()),
    );
    final configs = await repository.listConfigs();
    expect(configs.single.name, 'DeepSeek');
    expect(await repository.readApiKey(original.id), 'sk-test');
  });

  test('编辑不存在的方案抛出 StateError', () async {
    await expectLater(
      repository.saveConfig(_input(id: 'missing')),
      throwsA(isA<StateError>()),
    );
  });

  test('安全存储写入失败时阻止保存且不写 DB', () async {
    secrets.failWrites = true;
    await expectLater(
      repository.saveConfig(_input()),
      throwsA(isA<SecretStoreException>()),
    );
    expect(await repository.listConfigs(), isEmpty);
    expect(secrets.values, isEmpty);
  });

  test('安全存储读回失败时阻止保存并清理 Key', () async {
    secrets.failReads = true;
    await expectLater(
      repository.saveConfig(_input()),
      throwsA(isA<SecretStoreException>()),
    );
    expect(await repository.listConfigs(), isEmpty);
    expect(secrets.values, isEmpty);
  });

  test('安全存储读回不一致时阻止保存并清理 Key', () async {
    secrets.corruptWrites = true;
    await expectLater(
      repository.saveConfig(_input()),
      throwsA(isA<SecretStoreException>()),
    );
    expect(await repository.listConfigs(), isEmpty);
    expect(secrets.values, isEmpty);
  });

  test('loadActive 在 Key 缺失时返回 null，读取失败时抛 SecretStoreException', () async {
    expect(await repository.loadActive(), isNull);

    final config = await repository.saveConfig(_input());
    secrets.values.remove('readingbook.ai_key.${config.id}');
    expect(await repository.loadActive(), isNull);

    secrets.failReads = true;
    await expectLater(
      repository.loadActive(),
      throwsA(isA<SecretStoreException>()),
    );
  });

  test('删除当前方案后自动选中剩余第一项并删除 Key', () async {
    final first = await repository.saveConfig(_input(name: 'First'));
    final second = await repository.saveConfig(_input(name: 'Second'));

    await repository.deleteConfig(first.id);

    final remaining = await repository.listConfigs();
    expect(remaining, hasLength(1));
    expect(remaining.single.id, second.id);
    expect(remaining.single.isActive, isTrue);
    expect(secrets.values, isNot(contains('readingbook.ai_key.${first.id}')));

    await repository.deleteConfig(second.id);
    expect(await repository.listConfigs(), isEmpty);
    expect(await repository.getActiveConfig(), isNull);
  });

  test('安全存储删除失败时阻止删除方案', () async {
    final config = await repository.saveConfig(_input());
    secrets.failDeletes = true;
    await expectLater(
      repository.deleteConfig(config.id),
      throwsA(isA<SecretStoreException>()),
    );
    expect(await repository.listConfigs(), hasLength(1));
  });

  test('切换当前方案后只有一个 active', () async {
    final first = await repository.saveConfig(_input(name: 'First'));
    final second = await repository.saveConfig(_input(name: 'Second'));

    await repository.setActiveConfig(second.id);

    final configs = await repository.listConfigs();
    expect(configs.where((config) => config.isActive).single.id, second.id);
    expect((await repository.getActiveConfig())?.id, second.id);
    await expectLater(repository.setActiveConfig(first.id), completes);
    expect((await repository.getActiveConfig())?.id, first.id);
    await expectLater(
      repository.setActiveConfig('missing'),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('方案与 Key 跨“重启”保留', () async {
    final directory = await Directory.systemTemp.createTemp('readingbook_ai_');
    final file = File('${directory.path}/progress.sqlite');
    try {
      final firstDb = ProgressDatabase(NativeDatabase(file));
      final firstRepository = DriftAiConfigRepository(firstDb, secrets);
      final saved = await firstRepository.saveConfig(_input());
      await firstDb.close();

      final secondDb = ProgressDatabase(NativeDatabase(file));
      try {
        final secondRepository = DriftAiConfigRepository(secondDb, secrets);
        final active = await secondRepository.loadActive();
        expect(active?.config.id, saved.id);
        expect(active?.config.name, 'DeepSeek');
        expect(active?.apiKey, 'sk-test');
      } finally {
        await secondDb.close();
      }
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
