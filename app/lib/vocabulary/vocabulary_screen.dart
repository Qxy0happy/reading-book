import 'package:material_ui/material_ui.dart';

import '../bootstrap.dart';
import '../domain/models.dart';
import '../reader/explanation_controller.dart';
import '../reader/reader_screen.dart';
import '../reader/text_selection.dart';
import '../reader/widgets/explanation_sheet.dart';
import '../settings/api_config_screen.dart';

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

  String _entryKey(VocabularyEntry entry) =>
      '${entry.passageKey}\u0000${entry.sentenceKey}\u0000${entry.normalizedText}';

  String _sourceLabel(
    String passageKey,
    Map<String, PassageSummary> summaries,
  ) {
    final summary = summaries[passageKey];
    return summary == null ? passageKey : '${summary.year} · ${summary.label}';
  }

  String? _staleLabel(VocabularyEntry entry, Explanation? cache) {
    if (entry.contentVersion != _contentVersion) return '内容已更新';
    if (cache == null) return '缓存已失效';
    if (cache.contentVersion != _contentVersion) return '内容已更新';
    return null;
  }

  bool _matches(VocabularyEntry entry, Explanation? cache) {
    final query = _search.trim().toLowerCase();
    if (query.isEmpty) return true;
    final lemma = cache?.lemma.trim().isNotEmpty == true
        ? cache!.lemma
        : entry.selectedText;
    final fields = [lemma, entry.selectedText, cache?.contextMeaning ?? ''];
    return fields.any((field) => field.toLowerCase().contains(query));
  }

  Future<void> _setStatus(
    VocabularyEntry entry,
    VocabularyStatus status,
  ) async {
    try {
      await widget.dependencies.vocabularyRepository.setStatus(
        passageKey: entry.passageKey,
        sentenceKey: entry.sentenceKey,
        normalizedText: entry.normalizedText,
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
        content: const Text('原文无法定位，请回到正文重新查询'),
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

    Paragraph? paragraph;
    for (final candidate in content.paragraphs) {
      if (candidate.key == entry.paragraphKey) {
        paragraph = candidate;
        break;
      }
    }
    final sentences = content.sentencesFor(entry.paragraphKey);
    final hasSentence = sentences.any(
      (sentence) => sentence.key == entry.sentenceKey,
    );
    if (paragraph == null || !hasSentence) {
      _showUnlocatable(entry);
      return;
    }

    final mapper = ParagraphSelectionMapper.build(
      passageKey: entry.passageKey,
      paragraph: paragraph,
      sentences: sentences,
    );
    final info =
        mapper.infoForRange(start: entry.startOffset, end: entry.endOffset) ??
        mapper.infoForText(entry.selectedText);
    if (info == null) {
      _showUnlocatable(entry);
      return;
    }

    final controller = ExplanationController(
      query: info,
      aiConfigRepository: widget.dependencies.aiConfigRepository,
      gateway: widget.dependencies.aiGateway,
      contentVersion: _contentVersion,
      cacheRepository: widget.dependencies.explanationCacheRepository,
      vocabularyRepository: widget.dependencies.vocabularyRepository,
      entry: entry,
    );
    await showExplanationSheet(
      context,
      controller: controller,
      onOpenApiSettings: _openApiSettings,
    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('生词本')),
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
          return StreamBuilder<List<VocabularyEntry>>(
            stream: widget.dependencies.vocabularyRepository.watchAll(),
            initialData: const <VocabularyEntry>[],
            builder: (context, vocabularySnapshot) {
              if (vocabularySnapshot.hasError) {
                return _VocabularyMessage(
                  text: '无法读取生词：${vocabularySnapshot.error}',
                );
              }
              final entries =
                  vocabularySnapshot.data ?? const <VocabularyEntry>[];
              return StreamBuilder<List<Explanation>>(
                stream: widget.dependencies.explanationCacheRepository
                    .watchAll(),
                initialData: const <Explanation>[],
                builder: (context, cacheSnapshot) {
                  if (cacheSnapshot.hasError) {
                    return _VocabularyMessage(
                      text: '无法读取释义缓存：${cacheSnapshot.error}',
                    );
                  }
                  final caches = {
                    for (final cache
                        in cacheSnapshot.data ?? const <Explanation>[])
                      _entryKeyOf(
                        cache.passageKey,
                        cache.sentenceKey,
                        cache.normalizedText,
                      ): cache,
                  };
                  return _buildBody(entries, caches, summaries);
                },
              );
            },
          );
        },
      ),
    );
  }

  String _entryKeyOf(
    String passageKey,
    String sentenceKey,
    String normalizedText,
  ) => '$passageKey\u0000$sentenceKey\u0000$normalizedText';

  Widget _buildBody(
    List<VocabularyEntry> entries,
    Map<String, Explanation> caches,
    Map<String, PassageSummary> summaries,
  ) {
    final presentKeys = <String>{for (final entry in entries) entry.passageKey};
    final selectedPassage =
        _passageKey != null && presentKeys.contains(_passageKey)
        ? _passageKey
        : null;
    final visible =
        entries.where((entry) {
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
          return _matches(entry, caches[_entryKey(entry)]);
        }).toList()..sort((a, b) {
          final byUpdated = b.updatedAt.compareTo(a.updatedAt);
          return byUpdated != 0 ? byUpdated : a.id.compareTo(b.id);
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
              hintText: '搜索词条、查询词或释义',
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
              ? _VocabularyMessage(
                  text: entries.isEmpty ? '还没有生词' : '没有符合条件的生词',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 32),
                  itemCount: visible.length,
                  itemBuilder: (context, index) => _VocabularyTile(
                    entry: visible[index],
                    cache: caches[_entryKey(visible[index])],
                    sourceLabel: _sourceLabel(
                      visible[index].passageKey,
                      summaries,
                    ),
                    staleLabel: _staleLabel(
                      visible[index],
                      caches[_entryKey(visible[index])],
                    ),
                    onTap: () => _openEntry(visible[index]),
                    onToggleStatus: () => _setStatus(
                      visible[index],
                      visible[index].status == VocabularyStatus.learning
                          ? VocabularyStatus.mastered
                          : VocabularyStatus.learning,
                    ),
                  ),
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
    required this.entry,
    required this.cache,
    required this.sourceLabel,
    required this.staleLabel,
    required this.onTap,
    required this.onToggleStatus,
  });

  final VocabularyEntry entry;
  final Explanation? cache;
  final String sourceLabel;
  final String? staleLabel;
  final VoidCallback onTap;
  final VoidCallback onToggleStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lemma = cache?.lemma.trim().isNotEmpty == true
        ? cache!.lemma
        : entry.selectedText;
    final summary = cache?.contextMeaning.trim() ?? '';
    final isLearning = entry.status == VocabularyStatus.learning;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        key: ValueKey('vocabulary-item-${entry.id}'),
        title: Text(
          lemma,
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
                if (staleLabel != null)
                  Text(
                    staleLabel!,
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
