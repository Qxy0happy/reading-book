import 'package:material_ui/material_ui.dart';

import '../ai/ai_gateway.dart';
import '../ai/ai_protocol.dart';
import '../data/ai/secret_store.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';

String _effortLabel(ThinkingEffort effort) => switch (effort) {
  ThinkingEffort.defaultEffort => '默认',
  ThinkingEffort.low => '低',
  ThinkingEffort.medium => '中',
  ThinkingEffort.high => '高',
};

String _describeTestError(AiException error) {
  final detail = error.message.trim();
  if (detail.isEmpty || detail == error.userMessage) {
    return error.userMessage;
  }
  return '${error.userMessage}\n$detail';
}

class ApiConfigScreen extends StatefulWidget {
  const ApiConfigScreen({super.key, required this.repository, this.gateway});

  final AiConfigRepository repository;
  final AiGateway? gateway;

  @override
  State<ApiConfigScreen> createState() => _ApiConfigScreenState();
}

class _ApiConfigScreenState extends State<ApiConfigScreen> {
  List<AiConfig> _configs = const [];
  bool _loading = true;
  bool _busy = false;
  Object? _loadError;
  String? _testingId;
  final Map<String, String> _testMessages = {};
  final Map<String, bool> _testSucceeded = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
      _testingId = null;
    });
    _testMessages.clear();
    _testSucceeded.clear();
    try {
      final configs = await widget.repository.listConfigs();
      if (!mounted) return;
      setState(() {
        _configs = configs;
        _loading = false;
        _busy = false;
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

  Future<void> _activate(AiConfig config) async {
    if (config.isActive || _busy || _testingId != null) return;
    setState(() => _busy = true);
    try {
      await widget.repository.setActiveConfig(config.id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showMessage('切换失败：$error');
    }
  }

  Future<void> _openForm({AiConfig? config}) async {
    if (_busy) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _ApiConfigFormPage(
          repository: widget.repository,
          gateway: widget.gateway,
          config: config,
        ),
      ),
    );
    if (!mounted || saved != true) return;
    await _load();
    if (!mounted) return;
    _showMessage('已保存');
  }

  Future<void> _delete(AiConfig config) async {
    if (_busy || _testingId != null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除 API 方案'),
        content: Text('删除「${config.name}」后需要重新填写 API Key。'),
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
    setState(() => _busy = true);
    try {
      await widget.repository.deleteConfig(config.id);
      await _load();
      if (!mounted) return;
      _showMessage('已删除');
    } on SecretStoreException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showMessage('无法删除：${error.message}');
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showMessage('删除失败：$error');
    }
  }

  Future<void> _testCard(AiConfig config) async {
    final gateway = widget.gateway;
    if (gateway == null || _testingId != null || _busy) return;

    setState(() {
      _testingId = config.id;
      _testMessages.remove(config.id);
      _testSucceeded.remove(config.id);
    });

    try {
      final apiKey =
          (await widget.repository.readApiKey(config.id))?.trim() ?? '';
      if (apiKey.isEmpty) {
        _finishCardTest(
          config.id,
          '无法读取已保存的 API Key，请编辑方案后重新输入',
          succeeded: false,
        );
        return;
      }
      await gateway.testConnection(
        baseUrl: config.baseUrl,
        apiKey: apiKey,
        model: config.model,
        thinkingEffort: config.thinkingEffort,
      );
      _finishCardTest(config.id, '连接成功', succeeded: true);
    } on AiException catch (error) {
      _finishCardTest(config.id, _describeTestError(error), succeeded: false);
    } on SecretStoreException catch (error) {
      _finishCardTest(
        config.id,
        '无法读取已保存的 API Key：${error.message}',
        succeeded: false,
      );
    } catch (error) {
      _finishCardTest(config.id, '测试失败：$error', succeeded: false);
    }
  }

  void _finishCardTest(String id, String message, {required bool succeeded}) {
    if (!mounted) return;
    setState(() {
      _testingId = null;
      _testMessages[id] = message;
      _testSucceeded[id] = succeeded;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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
          : ListView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
              children: [
                Text(
                  '可保存多套 OpenAI 兼容方案，点击卡片切换当前方案。'
                  'API Key 仅保存在系统安全存储中，不写入阅读进度库。',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                if (_configs.isEmpty)
                  _EmptyState(onAdd: () => _openForm())
                else ...[
                  for (final config in _configs) ...[
                    _ConfigCard(
                      config: config,
                      busy: _busy,
                      testing: _testingId == config.id,
                      testDisabled:
                          _testingId != null && _testingId != config.id,
                      testMessage: _testMessages[config.id],
                      testSucceeded: _testSucceeded[config.id] ?? false,
                      onTap: () => _activate(config),
                      onEdit: () => _openForm(config: config),
                      onDelete: () => _delete(config),
                      onTest: widget.gateway == null
                          ? null
                          : () => _testCard(config),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton.icon(
                    key: const Key('api-config-add'),
                    onPressed: _busy ? null : () => _openForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('新增方案'),
                  ),
                ],
              ],
            ),
    );
  }
}

class _ConfigCard extends StatelessWidget {
  const _ConfigCard({
    required this.config,
    required this.busy,
    required this.testing,
    required this.testDisabled,
    required this.testMessage,
    required this.testSucceeded,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onTest,
  });

  final AiConfig config;
  final bool busy;
  final bool testing;
  final bool testDisabled;
  final String? testMessage;
  final bool testSucceeded;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onTest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            key: Key('api-config-card-${config.id}'),
            onTap: busy ? null : onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          config.name,
                          key: Key('api-config-card-name-${config.id}'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      if (config.isActive)
                        Container(
                          key: Key('api-config-card-active-${config.id}'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '当前方案',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    config.host,
                    key: Key('api-config-card-host-${config.id}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '模型：${config.model}',
                    key: Key('api-config-card-model-${config.id}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '思考强度：${_effortLabel(config.thinkingEffort)}',
                    key: Key('api-config-card-effort-${config.id}'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                if (onTest != null)
                  TextButton.icon(
                    key: Key('api-config-card-test-${config.id}'),
                    onPressed: busy || testDisabled ? null : onTest,
                    icon: testing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.network_check, size: 18),
                    label: Text(testing ? '正在测试…' : '测试连接'),
                  ),
                const Spacer(),
                IconButton(
                  key: Key('api-config-edit-${config.id}'),
                  tooltip: '编辑',
                  onPressed: busy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  key: Key('api-config-delete-${config.id}'),
                  tooltip: '删除',
                  onPressed: busy ? null : onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
          if (testMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                testMessage!,
                key: Key('api-config-card-test-result-${config.id}'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: testSucceeded
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      key: const Key('api-config-empty'),
      children: [
        const SizedBox(height: 40),
        Icon(
          Icons.key_off_outlined,
          size: 48,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 12),
        Text('尚未配置 API 方案', style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(
          '添加一套 OpenAI 兼容方案后即可查询语境释义。',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          key: const Key('api-config-add'),
          onPressed: onAdd,
          icon: const Icon(Icons.add),
          label: const Text('新增方案'),
        ),
      ],
    );
  }
}

class _ApiConfigFormPage extends StatefulWidget {
  const _ApiConfigFormPage({
    required this.repository,
    this.gateway,
    this.config,
  });

  final AiConfigRepository repository;
  final AiGateway? gateway;
  final AiConfig? config;

  @override
  State<_ApiConfigFormPage> createState() => _ApiConfigFormPageState();
}

class _ApiConfigFormPageState extends State<_ApiConfigFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _baseUrlController;
  late final TextEditingController _keyController;
  late final TextEditingController _modelController;

  late ThinkingEffort _thinkingEffort;
  bool _busy = false;
  bool _testing = false;
  String? _saveError;
  String? _testMessage;
  bool _testSucceeded = false;

  String? get _configId => widget.config?.id;

  @override
  void initState() {
    super.initState();
    final config = widget.config;
    _nameController = TextEditingController(text: config?.name ?? '');
    _baseUrlController = TextEditingController(text: config?.baseUrl ?? '');
    _keyController = TextEditingController();
    _modelController = TextEditingController(text: config?.model ?? '');
    _thinkingEffort = config?.thinkingEffort ?? ThinkingEffort.defaultEffort;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _baseUrlController.dispose();
    _keyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _saveError = null;
    });
    try {
      await widget.repository.saveConfig(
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
      Navigator.of(context).pop(true);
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
      appBar: AppBar(
        title: Text(_configId == null ? '新增 API 方案' : '编辑 API 方案'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
          children: [
            Text(
              'API Key 仅保存在系统安全存储中，不写入阅读进度库。',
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                const SizedBox(height: 6),
                Text(
                  '示例：\n'
                  'DeepSeek：https://api.deepseek.com\n'
                  'OpenAI：https://api.openai.com/v1\n'
                  'Gemini 兼容：'
                  'https://generativelanguage.googleapis.com/v1beta/openai',
                  key: const Key('api-config-base-url-examples'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('api-config-key'),
              controller: _keyController,
              // 不能使用 obscureText 或 visiblePassword：Flutter 会把密码位
              //（TYPE_TEXT_VARIATION_PASSWORD，0x80）一并下发，Honor 等系统
              // 安全输入法会切到 SecureIme，禁用粘贴与截图。普通文本输入类型
              // 且 enableSuggestions 为 true 时才是 NORMAL 变体；保存后列表
              // 仍只显示掩码。
              keyboardType: TextInputType.text,
              autocorrect: false,
              enableSuggestions: true,
              smartDashesType: SmartDashesType.disabled,
              smartQuotesType: SmartQuotesType.disabled,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'API Key',
                hintText: _configId == null
                    ? '新增方案时必填'
                    : '已保存 ••••••••（留空保持不变）',
                helperText: '只写入系统安全存储；编辑时可见，保存后仅显示掩码。',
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
                          child: CircularProgressIndicator(strokeWidth: 2),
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
            FilledButton(
              key: const Key('api-config-save'),
              onPressed: _busy || _testing ? null : _save,
              child: Text(_busy ? '正在保存…' : '保存'),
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
