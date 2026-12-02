import 'package:material_ui/material_ui.dart';

import '../ai/ai_gateway.dart';
import '../ai/ai_protocol.dart';
import '../data/ai/secret_store.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';

class ApiConfigScreen extends StatefulWidget {
  const ApiConfigScreen({super.key, required this.repository, this.gateway});

  final AiConfigRepository repository;
  final AiGateway? gateway;

  @override
  State<ApiConfigScreen> createState() => _ApiConfigScreenState();
}

class _ApiConfigScreenState extends State<ApiConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _baseUrlController = TextEditingController();
  final _keyController = TextEditingController();
  final _modelController = TextEditingController();

  String? _configId;
  ThinkingEffort _thinkingEffort = ThinkingEffort.defaultEffort;
  bool _loading = true;
  bool _busy = false;
  bool _testing = false;
  Object? _loadError;
  String? _saveError;
  String? _testMessage;
  bool _testSucceeded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _baseUrlController.dispose();
    _keyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final configs = await widget.repository.listConfigs();
      final config = configs.isEmpty ? null : configs.first;
      if (!mounted) return;
      setState(() {
        _configId = config?.id;
        _nameController.text = config?.name ?? '';
        _baseUrlController.text = config?.baseUrl ?? '';
        _modelController.text = config?.model ?? '';
        _keyController.clear();
        _thinkingEffort =
            config?.thinkingEffort ?? ThinkingEffort.defaultEffort;
        _loading = false;
        _busy = false;
        _testing = false;
        _testMessage = null;
        _testSucceeded = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _loading = false;
        _busy = false;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _saveError = null;
    });
    try {
      final saved = await widget.repository.saveConfig(
        AiConfigInput(
          id: _configId,
          name: _nameController.text,
          baseUrl: _baseUrlController.text,
          model: _modelController.text,
          thinkingEffort: _thinkingEffort,
          apiKey: _keyController.text.trim().isEmpty
              ? null
              : _keyController.text,
        ),
      );
      if (!mounted) return;
      setState(() {
        _configId = saved.id;
        _keyController.clear();
        _busy = false;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已保存')));
    } on SecretStoreException catch (error) {
      _showSaveError('无法保存：${error.message}');
    } on ArgumentError catch (error) {
      _showSaveError('${error.message ?? error}');
    } on StateError catch (error) {
      _showSaveError(error.message);
    } catch (error) {
      _showSaveError('保存失败：$error');
    }
  }

  void _showSaveError(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _saveError = message;
    });
  }

  Future<void> _delete() async {
    final id = _configId;
    if (id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除 API 方案'),
        content: const Text('删除后需要重新填写 API Key。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const Key('api-config-confirm-delete'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _saveError = null;
    });
    try {
      await widget.repository.deleteConfig(id);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('已删除')));
    } on SecretStoreException catch (error) {
      _showSaveError('无法删除：${error.message}');
    } catch (error) {
      _showSaveError('删除失败：$error');
    }
  }

  Future<void> _testConnection() async {
    final gateway = widget.gateway;
    if (gateway == null || _testing || _busy) return;

    final baseUrlError = _validateBaseUrl(_baseUrlController.text);
    if (baseUrlError != null) {
      _finishTest(baseUrlError, succeeded: false);
      return;
    }
    final modelError = _validateModel(_modelController.text);
    if (modelError != null) {
      _finishTest(modelError, succeeded: false);
      return;
    }

    setState(() {
      _testing = true;
      _testMessage = null;
    });

    try {
      var apiKey = _keyController.text.trim();
      if (apiKey.isEmpty) {
        final id = _configId;
        if (id == null) {
          _finishTest('请先填写 API Key', succeeded: false);
          return;
        }
        apiKey = (await widget.repository.readApiKey(id))?.trim() ?? '';
        if (apiKey.isEmpty) {
          _finishTest('无法读取已保存的 API Key，请重新输入', succeeded: false);
          return;
        }
      }

      await gateway.testConnection(
        baseUrl: _baseUrlController.text.trim(),
        apiKey: apiKey,
        model: _modelController.text.trim(),
        thinkingEffort: _thinkingEffort,
      );
      _finishTest('连接成功', succeeded: true);
    } on AiException catch (error) {
      _finishTest(_describeTestError(error), succeeded: false);
    } on SecretStoreException catch (error) {
      _finishTest('无法读取已保存的 API Key：${error.message}', succeeded: false);
    } catch (error) {
      _finishTest('测试失败：$error', succeeded: false);
    }
  }

  void _finishTest(String message, {required bool succeeded}) {
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testMessage = message;
      _testSucceeded = succeeded;
    });
  }

  String _describeTestError(AiException error) {
    final detail = error.message.trim();
    if (detail.isEmpty || detail == error.userMessage) {
      return error.userMessage;
    }
    return '${error.userMessage}\n$detail';
  }

  String _effortLabel(ThinkingEffort effort) => switch (effort) {
    ThinkingEffort.defaultEffort => '默认',
    ThinkingEffort.low => '低',
    ThinkingEffort.medium => '中',
    ThinkingEffort.high => '高',
  };

  String? _validateName(String? value) =>
      (value == null || value.trim().isEmpty) ? '配置名称不能为空' : null;

  String? _validateBaseUrl(String? value) {
    final uri = Uri.tryParse(value?.trim() ?? '');
    if (uri == null ||
        uri.scheme.toLowerCase() != 'https' ||
        uri.host.isEmpty) {
      return '请输入合法的 HTTPS URL';
    }
    return null;
  }

  String? _validateModel(String? value) =>
      (value == null || value.trim().isEmpty) ? '模型名称不能为空' : null;

  String? _validateKey(String? value) {
    if (_configId == null && (value == null || value.trim().isEmpty)) {
      return '新增方案时 API Key 不能为空';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('API 方案')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? _LoadError(error: _loadError!, onRetry: _load)
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
                children: [
                  Text(
                    '同一时间只使用一套方案。API Key 仅保存在系统安全存储中，'
                    '不写入阅读进度库。',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    key: const Key('api-config-name'),
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: '配置名称',
                      hintText: '例如 DeepSeek',
                    ),
                    validator: _validateName,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('api-config-base-url'),
                    controller: _baseUrlController,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Base URL',
                      hintText: 'https://api.deepseek.com',
                    ),
                    validator: _validateBaseUrl,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('api-config-key'),
                    controller: _keyController,
                    obscureText: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'API Key',
                      hintText: _configId == null
                          ? '新增方案时必填'
                          : '已保存 ••••••••（留空保持不变）',
                      helperText: '只写入系统安全存储，界面不显示明文。',
                    ),
                    validator: _validateKey,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('api-config-model'),
                    controller: _modelController,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: '模型名称',
                      hintText: '例如 deepseek-chat',
                    ),
                    validator: _validateModel,
                  ),
                  const SizedBox(height: 20),
                  Text('思考强度', style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    '默认不传参数，推理模型可能仍会思考；DeepSeek 官方端点将'
                    '「中」与「高」都映射为 high。',
                    key: const Key('api-config-thinking-hint'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final effort in ThinkingEffort.values)
                        ChoiceChip(
                          key: Key('api-config-thinking-${effort.wireName}'),
                          label: Text(_effortLabel(effort)),
                          selected: _thinkingEffort == effort,
                          onSelected: _busy || _testing
                              ? null
                              : (_) => setState(() {
                                  _thinkingEffort = effort;
                                  _testMessage = null;
                                }),
                        ),
                    ],
                  ),
                  if (widget.gateway != null) ...[
                    const SizedBox(height: 24),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        key: const Key('api-config-test'),
                        onPressed: _busy || _testing ? null : _testConnection,
                        icon: _testing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.network_check),
                        label: Text(_testing ? '正在测试…' : '测试连接'),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '测试会发起一次最小请求，消耗少量 token。',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (_testMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _testMessage!,
                        key: const Key('api-config-test-result'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: _testSucceeded
                              ? theme.colorScheme.primary
                              : theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ],
                  if (_saveError != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _saveError!,
                      key: const Key('api-config-error'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      if (_configId != null) ...[
                        OutlinedButton.icon(
                          key: const Key('api-config-delete'),
                          onPressed: _busy || _testing ? null : _delete,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('删除'),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: FilledButton(
                          key: const Key('api-config-save'),
                          onPressed: _busy || _testing ? null : _save,
                          child: Text(_busy ? '正在保存…' : '保存'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 40, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text('无法读取 API 方案', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              '$error',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      ),
    );
  }
}
