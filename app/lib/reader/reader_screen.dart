import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../bootstrap.dart';
import '../domain/models.dart';
import '../methods/method_module_screen.dart';
import '../questions/question_screen.dart';
import 'explanation_controller.dart';
import 'reader_controller.dart';
import 'text_selection.dart';
import 'widgets/explanation_sheet.dart';
import 'widgets/passage_reader.dart';
import '../settings/api_config_screen.dart';
import '../settings/settings_screen.dart';
import '../vocabulary/vocabulary_entry.dart';

enum _ReaderMenuAction { readingMethod, settings }

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.dependencies,
    required this.passageKey,
  });

  final AppDependencies dependencies;
  final String passageKey;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late final ReaderController _controller;
  late final Listenable _listenable;
  StreamSubscription<List<VocabularyEntry>>? _vocabularySubscription;
  List<VocabularyEntry> _vocabularyEntries = const [];

  @override
  void initState() {
    super.initState();
    _controller = ReaderController(
      contentRepository: widget.dependencies.contentRepository,
      progressRepository: widget.dependencies.progressRepository,
      settingsController: widget.dependencies.settingsController,
      passageKey: widget.passageKey,
    );
    _listenable = Listenable.merge([
      _controller,
      widget.dependencies.settingsController,
    ]);
    _vocabularySubscription = widget.dependencies.explanationStore
        .watchVocabulary()
        .listen((entries) {
          if (!mounted) return;
          setState(() => _vocabularyEntries = entries);
        });
    _controller.load();
  }

  @override
  void dispose() {
    _vocabularySubscription?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _openExplanation(TextSelectionInfo info) {
    final controller = ExplanationController(
      query: info,
      aiRequest: widget.dependencies.aiRequestRunner,
      contentVersion: widget.dependencies.contentVersion,
      explanationStore: widget.dependencies.explanationStore,
    );
    unawaited(
      showExplanationSheet(
        context,
        controller: controller,
        onOpenApiSettings: _openApiSettings,
      ),
    );
  }

  void _openVocabulary(VocabularyEntry entry) {
    final content = _controller.content;
    if (content == null) return;
    final opening = prepareVocabularyEntry(
      content: content,
      entry: entry,
      contentVersion: widget.dependencies.contentVersion,
      aiRequest: widget.dependencies.aiRequestRunner,
      explanationStore: widget.dependencies.explanationStore,
    );
    switch (opening) {
      case VocabularyEntryUnlocatable():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(unlocatableVocabularyEntryMessage)),
        );
      case VocabularyEntryLocated(:final controller):
        unawaited(
          showExplanationSheet(
            context,
            controller: controller,
            onOpenApiSettings: _openApiSettings,
          ),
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

  void _openQuestions(PassageContent content) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            QuestionScreen(dependencies: widget.dependencies, content: content),
      ),
    );
  }

  void _openReadingMethod() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MethodModuleScreen(
          dependencies: widget.dependencies,
          moduleKey: 'reading',
          moduleTitle: '阅读',
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          controller: widget.dependencies.settingsController,
          aiConfigRepository: widget.dependencies.aiConfigRepository,
          aiGateway: widget.dependencies.aiGateway,
          updateController: widget.dependencies.updateController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _listenable,
      builder: (context, _) {
        final settings = widget.dependencies.settingsController.settings;
        final content = _controller.content;
        final allExpanded =
            content != null &&
            content.paragraphs.isNotEmpty &&
            content.paragraphs.every(
              (paragraph) =>
                  _controller.expandedParagraphKeys.contains(paragraph.key),
            );
        return Scaffold(
          appBar: AppBar(
            title: Text(
              content?.passage.displayTitle ?? '阅读',
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              if (content != null)
                IconButton(
                  tooltip: _controller.isCurrentBookmarked ? '取消书签' : '添加书签',
                  icon: Icon(
                    _controller.isCurrentBookmarked
                        ? Icons.bookmark
                        : Icons.bookmark_border,
                  ),
                  onPressed: _controller.toggleBookmark,
                ),
              if (content != null && content.questions.isNotEmpty)
                TextButton(
                  key: const ValueKey('reader-open-questions'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => _openQuestions(content),
                  child: const Text('题目'),
                ),
              if (content != null)
                TextButton(
                  onPressed: allExpanded
                      ? _controller.hideAllTranslations
                      : _controller.showAllTranslations,
                  child: Text(allExpanded ? '隐藏译文' : '显示译文'),
                ),
              PopupMenuButton<_ReaderMenuAction>(
                key: const ValueKey('reader-more-menu'),
                tooltip: '更多',
                icon: const Icon(Icons.more_vert),
                onSelected: (action) {
                  switch (action) {
                    case _ReaderMenuAction.readingMethod:
                      _openReadingMethod();
                    case _ReaderMenuAction.settings:
                      _openSettings();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    key: ValueKey('reader-open-method'),
                    value: _ReaderMenuAction.readingMethod,
                    child: Text('阅读方法'),
                  ),
                  PopupMenuItem(
                    key: ValueKey('reader-open-settings'),
                    value: _ReaderMenuAction.settings,
                    child: Text('设置'),
                  ),
                ],
              ),
            ],
          ),
          body: _buildBody(settings),
        );
      },
    );
  }

  Widget _buildBody(ReaderSettings settings) {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_controller.error != null) {
      return _ReaderError(error: _controller.error!, onRetry: _controller.load);
    }
    final content = _controller.content;
    if (content == null) {
      return const Center(child: Text('没有可阅读的内容'));
    }
    return NotificationListener<ScrollEndNotification>(
      onNotification: (_) {
        _controller.updateCurrentParagraphFromKeys();
        return false;
      },
      child: PassageReader(
        controller: _controller,
        settings: settings,
        onExplain: _openExplanation,
        vocabularyEntries: _vocabularyEntries,
        contentVersion: widget.dependencies.contentVersion,
        onVocabularyTap: _openVocabulary,
      ),
    );
  }
}

class _ReaderError extends StatelessWidget {
  const _ReaderError({required this.error, required this.onRetry});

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
            Icon(
              Icons.menu_book_outlined,
              size: 40,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text('无法打开篇目', style: theme.textTheme.titleMedium),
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
