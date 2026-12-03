import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../ai/ai_gateway.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import '../settings/settings_controller.dart';
import '../update/update_controller.dart';
import '../update/update_section.dart';
import 'api_config_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    this.aiConfigRepository,
    this.aiGateway,
    this.updateController,
  });

  final SettingsController controller;
  final AiConfigRepository? aiConfigRepository;
  final AiGateway? aiGateway;
  final UpdateController? updateController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final settings = controller.settings;
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(title: const Text('设置')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
            children: [
              _SectionLabel('阅读排版'),
              const SizedBox(height: 8),
              Text(
                '字号 ${settings.fontSize.toStringAsFixed(0)}',
                style: theme.textTheme.bodyMedium,
              ),
              Slider(
                value: settings.fontSize.clamp(16, 24),
                min: 16,
                max: 24,
                divisions: 8,
                label: settings.fontSize.toStringAsFixed(0),
                onChanged: (value) =>
                    controller.update(settings.copyWith(fontSize: value)),
              ),
              const SizedBox(height: 8),
              Text(
                '行距 ${settings.lineHeight.toStringAsFixed(1)}',
                style: theme.textTheme.bodyMedium,
              ),
              Slider(
                value: settings.lineHeight.clamp(1.4, 2.0),
                min: 1.4,
                max: 2.0,
                divisions: 6,
                label: settings.lineHeight.toStringAsFixed(1),
                onChanged: (value) =>
                    controller.update(settings.copyWith(lineHeight: value)),
              ),
              const SizedBox(height: 24),
              _SectionLabel('主题'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final themeOption in ReaderTheme.values)
                    ChoiceChip(
                      label: Text(_themeLabel(themeOption)),
                      selected: settings.theme == themeOption,
                      onSelected: (_) => controller.update(
                        settings.copyWith(theme: themeOption),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              _SectionLabel('译文'),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('打开篇目时显示译文'),
                subtitle: const Text('仍可逐段切换译文'),
                value: settings.showTranslations,
                onChanged: (value) => controller.update(
                  settings.copyWith(showTranslations: value),
                ),
              ),
              if (aiConfigRepository != null) ...[
                const SizedBox(height: 24),
                _SectionLabel('AI 释义'),
                const SizedBox(height: 4),
                Text(
                  '选中 1–5 个英文词后，查询词、所在段落与该句译文会发送到你配置的'
                  ' API 端点，用于生成语境释义。API Key 仅保存在系统安全存储中，'
                  '不写入阅读进度库。',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.key_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    title: const Text('API 方案'),
                    subtitle: const Text('管理 Base URL、API Key 与模型'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ApiConfigScreen(
                          repository: aiConfigRepository!,
                          gateway: aiGateway,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (updateController != null && Platform.isAndroid) ...[
                const SizedBox(height: 24),
                _SectionLabel('关于与更新'),
                const SizedBox(height: 8),
                UpdateSection(controller: updateController!),
              ],
            ],
          ),
        );
      },
    );
  }

  String _themeLabel(ReaderTheme theme) => switch (theme) {
    ReaderTheme.paper => '纸色',
    ReaderTheme.dark => '暗色',
    ReaderTheme.eyeCare => '护眼',
  };
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.primary,
        letterSpacing: 0.6,
      ),
    );
  }
}
