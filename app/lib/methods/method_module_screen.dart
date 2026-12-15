import 'package:material_ui/material_ui.dart';

import '../bootstrap.dart';
import '../domain/models.dart';
import 'decision_wizard_screen.dart';
import 'markdown_view.dart';
import 'method_document_screen.dart';

class MethodModuleScreen extends StatefulWidget {
  const MethodModuleScreen({
    super.key,
    required this.dependencies,
    required this.moduleKey,
    this.moduleTitle,
  });

  final AppDependencies dependencies;
  final String moduleKey;
  final String? moduleTitle;

  @override
  State<MethodModuleScreen> createState() => _MethodModuleScreenState();
}

class _MethodModuleScreenState extends State<MethodModuleScreen> {
  late final Future<MethodModuleDetail> _detailFuture;

  @override
  void initState() {
    super.initState();
    _detailFuture = widget.dependencies.contentRepository.loadMethodModule(
      widget.moduleKey,
    );
  }

  void _openDocument(MethodDocument document) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MethodDocumentScreen(document: document),
      ),
    );
  }

  void _openWizard(MethodModuleDetail detail) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DecisionWizardScreen(
          dependencies: widget.dependencies,
          moduleKey: detail.module.key,
          moduleTitle: detail.module.title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MethodModuleDetail>(
      future: _detailFuture,
      builder: (context, snapshot) {
        final title =
            snapshot.data?.module.title ?? widget.moduleTitle ?? '冲刺方法';
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: _buildBody(context, snapshot),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncSnapshot<MethodModuleDetail> snapshot,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            '无法读取方法模块：${snapshot.error}',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    final detail = snapshot.data!;
    final module = detail.module;
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text(
          module.subtitle,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          module.tagline,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '作者：${module.author} · 学习笔记 · ${module.sourceNote}',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          margin: EdgeInsets.zero,
          child: InkWell(
            key: const ValueKey('module-open-wizard'),
            borderRadius: BorderRadius.circular(12),
            onTap: () => _openWizard(detail),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.help_outline, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '开始决策向导',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '一屏选择你的情况，立即给出下一步建议。',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const _SectionTitle('核心框架'),
        const SizedBox(height: 8),
        MethodMarkdown(data: detail.core.markdown),
        if (detail.chapters.isNotEmpty) ...[
          const SizedBox(height: 20),
          const _SectionTitle('章节'),
          const SizedBox(height: 8),
          for (final chapter in detail.chapters) ...[
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                key: ValueKey('module-chapter-${chapter.key}'),
                title: Text(chapter.title),
                subtitle: chapter.summary.isEmpty
                    ? null
                    : Text(chapter.summary),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openDocument(chapter),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
        const SizedBox(height: 12),
        const _SectionTitle('速查与附录'),
        const SizedBox(height: 8),
        _DocumentEntry(
          key: const ValueKey('module-open-cheatsheet'),
          icon: Icons.bolt_outlined,
          title: '速查',
          subtitle: '规则、阈值与决策表',
          onTap: () => _openDocument(detail.cheatsheet),
        ),
        const SizedBox(height: 8),
        _DocumentEntry(
          key: const ValueKey('module-open-glossary'),
          icon: Icons.translate_outlined,
          title: '术语',
          subtitle: '该方法专用词汇与定义',
          onTap: () => _openDocument(detail.glossary),
        ),
        const SizedBox(height: 8),
        _DocumentEntry(
          key: const ValueKey('module-open-patterns'),
          icon: Icons.build_outlined,
          title: '技法',
          subtitle: '可操作步骤与模板',
          onTap: () => _openDocument(detail.patterns),
        ),
        const SizedBox(height: 16),
        ExpansionTile(
          key: const ValueKey('module-provenance'),
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          title: const Text('来源与范围'),
          subtitle: Text(module.sourceNote),
          children: [
            if (module.sourceList.isNotEmpty) ...[
              MethodMarkdown(data: module.sourceList),
              const SizedBox(height: 8),
            ],
            MethodMarkdown(data: module.scopeNote),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '方法内容来自王无术考研英语视频笔记，仅供个人学习。',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _DocumentEntry extends StatelessWidget {
  const _DocumentEntry({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
