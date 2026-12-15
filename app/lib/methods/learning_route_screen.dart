import 'package:material_ui/material_ui.dart';

import '../bootstrap.dart';
import '../domain/models.dart';
import 'method_module_screen.dart';

class LearningRouteScreen extends StatefulWidget {
  const LearningRouteScreen({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<LearningRouteScreen> createState() => _LearningRouteScreenState();
}

class _LearningRouteScreenState extends State<LearningRouteScreen> {
  late final Future<List<MethodModule>> _modulesFuture;

  static const _problemEntries = [
    (moduleKey: 'planning', problem: '时间不够 / 不会安排'),
    (moduleKey: 'vocab', problem: '单词背不下来 / 词表不会选'),
    (moduleKey: 'reading', problem: '阅读做不完 / 总选错'),
    (moduleKey: 'cloze', problem: '完形找不到对应'),
    (moduleKey: 'writing', problem: '作文无从下笔'),
  ];

  static const _timelineNotes = {
    'planning': '先定 100/42 小时预算与五三原则；可用 2004–2025 Part A 真题做三遍刷题。',
    'vocab': '先过「三个读懂」；在阅读页查词、加入生词本巩固。',
    'reading': 'Part A 篇目配合一图流；题目页的「阅读方法」可直接打开决策向导。',
    'cloze': '本 app 暂未收录完形真题练习，这里只提供方法。',
    'writing': '本 app 暂未收录写作真题练习，这里只提供方法。',
  };

  @override
  void initState() {
    super.initState();
    _modulesFuture = widget.dependencies.contentRepository.listMethodModules();
  }

  void _openModule(MethodModule module) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MethodModuleScreen(
          dependencies: widget.dependencies,
          moduleKey: module.key,
          moduleTitle: module.title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('学习路线')),
      body: FutureBuilder<List<MethodModule>>(
        future: _modulesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  '无法读取冲刺方法：${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final modules = snapshot.data ?? const <MethodModule>[];
          final byKey = {for (final module in modules) module.key: module};
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Text(
                '先看你现在卡在哪，再按备考顺序走一遍。',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '方法内容来自王无术考研英语视频笔记，仅供个人学习。',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '你现在卡在哪',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final entry in _problemEntries)
                if (byKey[entry.moduleKey] case final module?) ...[
                  Card(
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      key: ValueKey('route-problem-${module.key}'),
                      title: Text(entry.problem),
                      subtitle: Text('${module.title} · ${module.tagline}'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openModule(module),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              const SizedBox(height: 12),
              Text(
                '按备考顺序',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final module in modules) ...[
                Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    key: ValueKey('route-timeline-${module.key}'),
                    title: Text('${module.displayOrder}. ${module.title}'),
                    subtitle: Text(
                      _timelineNotes[module.key] ?? module.tagline,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openModule(module),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 8),
              Text(
                '本 app 已收录 2004–2025 年 Part A 真题与题目；完形与写作暂无真题练习内容。',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
