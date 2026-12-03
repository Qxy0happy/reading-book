import 'package:material_ui/material_ui.dart';

import 'update_controller.dart';

class UpdateSection extends StatelessWidget {
  const UpdateSection({super.key, required this.controller});

  final UpdateController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '已安装版本 ${controller.installedVersionLabel}',
                  key: const Key('update-installed-version'),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                ..._body(theme),
                if (controller.errorMessage != null &&
                    controller.status != UpdateStatus.error) ...[
                  const SizedBox(height: 8),
                  _errorText(theme, controller.errorMessage!),
                ],
                if (controller.notice != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    controller.notice!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _body(ThemeData theme) {
    switch (controller.status) {
      case UpdateStatus.idle:
        return [
          _hint(theme, '从 GitHub Releases 检查新版本。'),
          const SizedBox(height: 8),
          FilledButton(
            key: const Key('update-check'),
            onPressed: controller.check,
            child: const Text('检查更新'),
          ),
        ];
      case UpdateStatus.checking:
        return [_busy(theme, '正在检查…')];
      case UpdateStatus.upToDate:
        return [
          Text('已是最新版本。', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 4),
          TextButton(
            key: const Key('update-check'),
            onPressed: controller.check,
            child: const Text('重新检查'),
          ),
        ];
      case UpdateStatus.installedNewer:
        return [
          Text('已安装版本高于当前发布版本。', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 4),
          TextButton(
            key: const Key('update-check'),
            onPressed: controller.check,
            child: const Text('重新检查'),
          ),
        ];
      case UpdateStatus.available:
        return [
          Text(
            '发现新版本 ${controller.availableVersionLabel}',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          _hint(theme, '安装包大小 ${controller.availableSizeLabel}'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton(
                key: const Key('update-open-release'),
                onPressed: controller.openReleasePage,
                child: const Text('查看更新说明'),
              ),
              FilledButton(
                key: const Key('update-download'),
                onPressed: controller.download,
                child: const Text('下载'),
              ),
            ],
          ),
        ];
      case UpdateStatus.needsPermission:
        return [
          Text('需要允许安装未知应用', style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          _hint(theme, '请在系统设置中允许本应用安装应用，然后返回重试。'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              FilledButton(
                key: const Key('update-open-settings'),
                onPressed: controller.openInstallSettings,
                child: const Text('打开系统设置'),
              ),
              TextButton(
                key: const Key('update-retry-permission'),
                onPressed: controller.retryAfterPermission,
                child: const Text('已授权，重试'),
              ),
            ],
          ),
        ];
      case UpdateStatus.downloading:
        return [
          LinearProgressIndicator(value: controller.progress),
          const SizedBox(height: 6),
          Text(
            '正在下载 ${controller.progressLabel}',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          TextButton(
            key: const Key('update-cancel'),
            onPressed: controller.cancelDownload,
            child: const Text('取消'),
          ),
        ];
      case UpdateStatus.downloaded:
        return [
          Text('安装包已下载并通过校验。', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              FilledButton(
                key: const Key('update-install'),
                onPressed: controller.install,
                child: const Text('安装'),
              ),
              OutlinedButton(
                key: const Key('update-open-release'),
                onPressed: controller.openReleasePage,
                child: const Text('查看更新说明'),
              ),
            ],
          ),
        ];
      case UpdateStatus.installing:
        return [_busy(theme, '正在打开系统安装器…')];
      case UpdateStatus.error:
        return [
          _errorText(
            theme,
            controller.errorMessage ?? '检查更新失败',
            key: const Key('update-error'),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              FilledButton(
                key: const Key('update-retry'),
                onPressed: controller.check,
                child: const Text('重试'),
              ),
              TextButton(
                key: const Key('update-open-fallback'),
                onPressed: controller.openFallbackPage,
                child: const Text('在浏览器打开 Release'),
              ),
            ],
          ),
        ];
    }
  }

  Widget _busy(ThemeData theme, String text) {
    return Row(
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 8),
        Text(text, style: theme.textTheme.bodyMedium),
      ],
    );
  }

  Widget _hint(ThemeData theme, String text) {
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }

  Widget _errorText(ThemeData theme, String text, {Key? key}) {
    return Text(
      text,
      key: key,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.error,
      ),
    );
  }
}
