import 'package:material_ui/material_ui.dart';

import '../bootstrap.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import '../methods/method_module_screen.dart';
import '../reader/reader_screen.dart';
import '../reader/widgets/explanation_sheet.dart';
import '../settings/api_config_screen.dart';
import 'vocabulary_entry.dart';

enum _VocabularyFilter { learning, mastered, all }

class VocabularyScreen extends StatefulWidget {
  const VocabularyScreen({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends State<VocabularyScreen> {
  late Future<List<PassageSummary>> _passagesFuture;
  final TextEditingController _searchController = TextEditingController();
  _VocabularyFilter _filter = _VocabularyFilter.learning;
  String? _passageKey;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _passagesFuture = widget.dependencies.contentRepository.listPassages();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _contentVersion => widget.dependencies.contentVersion;

  String _sourceLabel(
    String passageKey,
    Map<String, PassageSummary> summaries,
  ) {
    final summary = summaries[passageKey];
    return summary == null ? passageKey : '${summary.year} · ${summary.label}';
  }

  bool _matches(VocabularyItem item) {
    final query = _search.trim().toLowerCase();
    if (query.isEmpty) return true;
    final fields = [item.lemma, item.entry.selectedText, item.contextMeaning];
    return fields.any((field) => field.toLowerCase().contains(query));
  }

  Future<void> _setStatus(
    VocabularyEntry entry,
    VocabularyStatus status,
  ) async {
    try {
      await widget.dependencies.explanationStore.setVocabularyStatus(
        entry: entry,
        status: status,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('更新生词状态失败：$error')));
    }
  }

  void _showUnlocatable(VocabularyEntry entry) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text(unlocatableVocabularyEntryMessage),
        action: SnackBarAction(
          label: '打开正文',
          onPressed: () => _openReader(entry.passageKey),
        ),
      ),
    );
  }

  void _openReader(String passageKey) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          dependencies: widget.dependencies,
          passageKey: passageKey,
        ),
      ),
    );
  }

  Future<void> _openEntry(VocabularyEntry entry) async {
    final PassageContent content;
    try {
      content = await widget.dependencies.contentRepository.loadPassage(
        entry.passageKey,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('无法加载原文：$error')));
      return;
    }
    if (!mounted) return;

    final opening = prepareVocabularyEntry(
      content: content,
      entry: entry,
      contentVersion: _contentVersion,
      aiRequest: widget.dependencies.aiRequestRunner,
      explanationStore: widget.dependencies.explanationStore,
    );
    switch (opening) {
      case VocabularyEntryUnlocatable():
        _showUnlocatable(entry);
      case VocabularyEntryLocated(:final controller):
        await showExplanationSheet(
          context,
          controller: controller,
          onOpenApiSettings: _openApiSettings,
        );
    }
  }

  void _openApiSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ApiConfigScreen(
          repository: widget.dependencies.aiConfigRepository,
          gateway: widget.dependencies.aiGateway,
        ),
      ),
    );
  }

  void _openVocabularyMethod() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MethodModuleScreen(
          dependencies: widget.dependencies,
          moduleKey: 'vocab',
          moduleTitle: '词汇',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('生词本'),
        actions: [
          TextButton(
            key: const ValueKey('vocabulary-open-vocab-method'),
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: _openVocabularyMethod,
            child: const Text('背词方法'),
          ),
        ],
      ),
      body: FutureBuilder<List<PassageSummary>>(
        future: _passagesFuture,
        builder: (context, passagesSnapshot) {
          if (passagesSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (passagesSnapshot.hasError) {
            return _VocabularyMessage(text: '无法读取篇目：${passagesSnapshot.error}');
          }
          final passages = passagesSnapshot.data ?? const <PassageSummary>[];
          final summaries = {
            for (final passage in passages) passage.key: passage,
          };
          return StreamBuilder<List<VocabularyItem>>(
            stream: widget.dependencies.explanationStore.watchVocabularyItems(
              contentVersion: _contentVersion,
            ),
            initialData: const <VocabularyItem>[],
            builder: (context, itemsSnapshot) {
              if (itemsSnapshot.hasError) {
                return _VocabularyMessage(
                  text: '无法读取生词：${itemsSnapshot.error}',
                );
              }
              final items = itemsSnapshot.data ?? const <VocabularyItem>[];
              return _buildBody(items, summaries);
            },
          );
        },
      ),
    );
  }

  Widget _buildBody(
    List<VocabularyItem> items,
    Map<String, PassageSummary> summaries,
  ) {
    final presentKeys = <String>{
      for (final item in items) item.entry.passageKey,
    };
    final selectedPassage =
        _passageKey != null && presentKeys.contains(_passageKey)
        ? _passageKey
        : null;
    final visible =
        items.where((item) {
          final entry = item.entry;
          if (selectedPassage != null && entry.passageKey != selectedPassage) {
            return false;
          }
          final statusMatches = switch (_filter) {
            _VocabularyFilter.learning =>
              entry.status == VocabularyStatus.learning,
            _VocabularyFilter.mastered =>
              entry.status == VocabularyStatus.mastered,
            _VocabularyFilter.all => true,
          };
          if (!statusMatches) return false;
          return _matches(item);
        }).toList()..sort((a, b) {
          final byUpdated = b.entry.updatedAt.compareTo(a.entry.updatedAt);
          return byUpdated != 0 ? byUpdated : a.entry.id.compareTo(b.entry.id);
        });

    final passageKeys = presentKeys.toList()
      ..sort((a, b) {
        final left = summaries[a];
        final right = summaries[b];
        final byYear = (right?.year ?? 0).compareTo(left?.year ?? 0);
        if (byYear != 0) return byYear;
        return (left?.displayOrder ?? 0).compareTo(right?.displayOrder ?? 0);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            key: const ValueKey('vocabulary-search'),
            controller: _searchController,
            onChanged: (value) => setState(() => _search = value),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: '搜索词条原形、查询词或语境释义',
              border: OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _filterChip(
                key: 'vocabulary-filter-learning',
                label: '未掌握',
                value: _VocabularyFilter.learning,
              ),
              _filterChip(
                key: 'vocabulary-filter-mastered',
                label: '已掌握',
                value: _VocabularyFilter.mastered,
              ),
              _filterChip(
                key: 'vocabulary-filter-all',
                label: '全部',
                value: _VocabularyFilter.all,
              ),
              if (passageKeys.isNotEmpty)
                DropdownButton<String?>(
                  key: const ValueKey('vocabulary-passage-filter'),
                  value: selectedPassage,
                  isDense: true,
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('全部篇目'),
                    ),
                    for (final key in passageKeys)
                      DropdownMenuItem<String?>(
                        value: key,
                        child: Text(_sourceLabel(key, summaries)),
                      ),
                  ],
                  onChanged: (value) => setState(() => _passageKey = value),
                ),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? _VocabularyMessage(text: items.isEmpty ? '还没有生词' : '没有符合条件的生词')
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 32),
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final item = visible[index];
                    return _VocabularyTile(
                      item: item,
                      sourceLabel: _sourceLabel(
                        item.entry.passageKey,
                        summaries,
                      ),
                      onTap: () => _openEntry(item.entry),
                      onToggleStatus: () => _setStatus(
                        item.entry,
                        item.entry.status == VocabularyStatus.learning
                            ? VocabularyStatus.mastered
                            : VocabularyStatus.learning,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  ChoiceChip _filterChip({
    required String key,
    required String label,
    required _VocabularyFilter value,
  }) {
    return ChoiceChip(
      key: ValueKey(key),
      label: Text(label),
      selected: _filter == value,
      onSelected: (_) => setState(() => _filter = value),
    );
  }
}

class _VocabularyTile extends StatelessWidget {
  const _VocabularyTile({
    required this.item,
    required this.sourceLabel,
    required this.onTap,
    required this.onToggleStatus,
  });

  final VocabularyItem item;
  final String sourceLabel;
  final VoidCallback onTap;
  final VoidCallback onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entry = item.entry;
    final summary = item.contextMeaning;
    final isLearning = entry.status == VocabularyStatus.learning;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        key: ValueKey('vocabulary-item-${entry.id}'),
        title: Text(
          item.lemma,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (summary.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  sourceLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  isLearning ? '未掌握' : '已掌握',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (item.staleLabel != null)
                  Text(
                    item.staleLabel!,
                    key: ValueKey('vocabulary-stale-${entry.id}'),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
              ],
            ),
          ],
        ),
        trailing: IconButton(
          tooltip: isLearning ? '标记已掌握' : '取消已掌握',
          icon: Icon(isLearning ? Icons.check_circle_outline : Icons.undo),
          onPressed: onToggleStatus,
        ),
        onTap: onTap,
      ),
    );
  }
}

class _VocabularyMessage extends StatelessWidget {
  const _VocabularyMessage({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
