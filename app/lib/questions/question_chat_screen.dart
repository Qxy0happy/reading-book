import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../bootstrap.dart';
import '../domain/models.dart';
import '../settings/api_config_screen.dart';
import 'question_chat_controller.dart';
import 'question_text.dart';

class QuestionChatScreen extends StatefulWidget {
  const QuestionChatScreen({
    super.key,
    required this.dependencies,
    required this.content,
    required this.question,
  });

  final AppDependencies dependencies;
  final PassageContent content;
  final Question question;

  @override
  State<QuestionChatScreen> createState() => _QuestionChatScreenState();
}

class _QuestionChatScreenState extends State<QuestionChatScreen> {
  late final QuestionChatController _controller;
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = QuestionChatController(
      content: widget.content,
      question: widget.question,
      chatRepository: widget.dependencies.questionChatRepository,
      aiConfigRepository: widget.dependencies.aiConfigRepository,
      gateway: widget.dependencies.aiGateway,
    );
    _controller.addListener(_onControllerChanged);
    unawaited(_controller.load());
  }

  void _onControllerChanged() {
    if (!mounted) return;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _scrollToBottom() {
    if (!mounted || !_scroll.hasClients) return;
    _scroll.jumpTo(_scroll.position.maxScrollExtent);
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_controller.isStreaming) return;
    final text = _input.text;
    if (text.trim().isEmpty) return;
    _input.clear();
    await _controller.send(text);
  }

  Future<void> _confirmClear() async {
    if (_controller.messages.isEmpty && _controller.streamingText.isEmpty) {
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空对话？'),
        content: const Text('这道题的全部对话记录会被删除。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            key: const ValueKey('question-chat-clear-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _controller.clear();
  }

  Future<void> _openApiSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ApiConfigScreen(
          repository: widget.dependencies.aiConfigRepository,
          gateway: widget.dependencies.aiGateway,
        ),
      ),
    );
    if (!mounted) return;
    await _controller.refreshConfig();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canClear =
        _controller.messages.isNotEmpty || _controller.streamingText.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: Text('问 AI · 第 ${widget.question.number} 题'),
        actions: [
          IconButton(
            key: const ValueKey('question-chat-clear'),
            tooltip: '清空对话',
            onPressed: canClear ? _confirmClear : null,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: _QuestionContextCard(question: widget.question),
              ),
            ),
            if (_controller.configChecked && !_controller.hasUsableConfig)
              _ConfigBanner(
                configError: _controller.configError,
                onOpenApiSettings: _openApiSettings,
              ),
            Expanded(child: _buildMessages(theme)),
            if (_controller.errorMessage != null)
              _ErrorBanner(
                message: _controller.errorMessage!,
                onDismiss: _controller.clearError,
              ),
            _buildComposer(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildMessages(ThemeData theme) {
    if (_controller.isLoading && _controller.messages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final messages = _controller.messages;
    final streaming = _controller.isStreaming;
    if (messages.isEmpty && !streaming) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            '针对这道题提问，例如：\n'
            '为什么答案是 ${widget.question.answerKey}？\n'
            '把正确选项对应的原文找出来。',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.6,
            ),
          ),
        ),
      );
    }
    final count = messages.length + (streaming ? 1 : 0);
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      itemCount: count,
      itemBuilder: (context, index) {
        if (index < messages.length) {
          return _MessageBubble(message: messages[index]);
        }
        return _StreamingBubble(text: _controller.streamingText);
      },
    );
  }

  Widget _buildComposer(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              decoration: const InputDecoration(
                hintText: '问这道题的答案、选项或原文依据…',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 6),
          if (_controller.isStreaming)
            IconButton.filledTonal(
              key: const ValueKey('question-chat-stop'),
              tooltip: '停止',
              onPressed: _controller.stop,
              icon: const Icon(Icons.stop),
            )
          else
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _input,
              builder: (context, value, _) => IconButton.filled(
                key: const ValueKey('question-chat-send'),
                tooltip: '发送',
                onPressed: value.text.trim().isEmpty ? null : _send,
                icon: const Icon(Icons.send),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuestionContextCard extends StatefulWidget {
  const _QuestionContextCard({required this.question});

  final Question question;

  @override
  State<_QuestionContextCard> createState() => _QuestionContextCardState();
}

class _QuestionContextCardState extends State<_QuestionContextCard> {
  bool _explanationExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final question = widget.question;
    final explanation = question.explanation?.trim();
    final long = (explanation?.length ?? 0) > 600;
    final visible = explanation == null || explanation.isEmpty
        ? null
        : long && !_explanationExpanded
        ? collapseExplanation(explanation)
        : explanation;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '第 ${question.number} 题',
              style: theme.textTheme.labelLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              question.stemEn,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.45,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            for (final option in question.options)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '${option.key}. ${option.textEn}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.35,
                    color: option.key == question.answerKey
                        ? theme.colorScheme.primary
                        : null,
                    fontWeight: option.key == question.answerKey
                        ? FontWeight.w700
                        : null,
                  ),
                ),
              ),
            const SizedBox(height: 4),
            Text(
              '答案：${question.answerKey}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (visible != null) ...[
              const SizedBox(height: 6),
              Text(
                '资料解析 · '
                '${questionExplanationSourceLabel(question.explanationSource)}',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                visible,
                style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
              ),
              if (long)
                TextButton(
                  key: const ValueKey('question-chat-explanation-toggle'),
                  onPressed: () => setState(
                    () => _explanationExpanded = !_explanationExpanded,
                  ),
                  child: Text(_explanationExpanded ? '收起' : '展开全文'),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final QuestionChatMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isUser
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          message.content,
          style: theme.textTheme.bodyMedium?.copyWith(
            height: 1.5,
            color: isUser
                ? theme.colorScheme.onPrimaryContainer
                : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _StreamingBubble extends StatelessWidget {
  const _StreamingBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: text.trim().isEmpty
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text('正在回答…', style: theme.textTheme.bodySmall),
                ],
              )
            : Text(
                text,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
      ),
    );
  }
}

class _ConfigBanner extends StatelessWidget {
  const _ConfigBanner({
    required this.configError,
    required this.onOpenApiSettings,
  });

  final String? configError;
  final VoidCallback onOpenApiSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('question-chat-config-banner'),
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
      child: Row(
        children: [
          Icon(
            Icons.key_off_outlined,
            size: 16,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              configError == null
                  ? '没有可用的 API 方案或 Key'
                  : '无法读取 API 方案：$configError',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          TextButton(
            key: const ValueKey('question-chat-config-action'),
            onPressed: onOpenApiSettings,
            child: const Text('配置 API 方案'),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      key: const ValueKey('question-chat-error'),
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
      color: theme.colorScheme.errorContainer,
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            size: 16,
            color: theme.colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close, size: 18),
            color: theme.colorScheme.onErrorContainer,
            tooltip: '关闭',
          ),
        ],
      ),
    );
  }
}
