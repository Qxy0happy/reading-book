import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../bootstrap.dart';
import '../domain/models.dart';
import '../methods/decision_wizard_screen.dart';
import 'question_chat_screen.dart';
import 'question_text.dart';

class QuestionScreen extends StatefulWidget {
  const QuestionScreen({
    super.key,
    required this.dependencies,
    required this.content,
  });

  final AppDependencies dependencies;
  final PassageContent content;

  @override
  State<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends State<QuestionScreen> {
  final Set<int> _revealed = {};
  Set<int> _withHistory = const {};

  @override
  void initState() {
    super.initState();
    unawaited(_loadHistory());
  }

  Future<void> _loadHistory() async {
    try {
      final numbers = await widget.dependencies.questionChatRepository
          .questionNumbersWithMessages(widget.content.passage.key);
      if (!mounted) return;
      setState(() => _withHistory = numbers);
    } catch (error) {
      debugPrint('读取讲题对话记录失败：$error');
    }
  }

  Future<void> _openChat(Question question) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QuestionChatScreen(
          dependencies: widget.dependencies,
          content: widget.content,
          question: question,
        ),
      ),
    );
    if (!mounted) return;
    await _loadHistory();
  }

  void _reveal(int number) {
    setState(() => _revealed.add(number));
  }

  void _openReadingMethod() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DecisionWizardScreen(
          dependencies: widget.dependencies,
          moduleKey: 'reading',
          moduleTitle: '阅读',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.content;
    return Scaffold(
      appBar: AppBar(
        title: const Text('题目'),
        actions: [
          TextButton(
            key: const ValueKey('question-open-reading-method'),
            style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
            onPressed: _openReadingMethod,
            child: const Text('阅读方法'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _QuestionHeader(passage: content.passage),
          const SizedBox(height: 12),
          if (content.questions.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: Text('这篇还没有可用的题目')),
            )
          else
            for (final question in content.questions) ...[
              _QuestionCard(
                question: question,
                revealed: _revealed.contains(question.number),
                hasHistory: _withHistory.contains(question.number),
                onReveal: () => _reveal(question.number),
                onChat: () => _openChat(question),
              ),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

class _QuestionHeader extends StatelessWidget {
  const _QuestionHeader({required this.passage});

  final Passage passage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${passage.year} 年英语（一）',
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          passage.displayTitle,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          passage.label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.revealed,
    required this.hasHistory,
    required this.onReveal,
    required this.onChat,
  });

  final Question question;
  final bool revealed;
  final bool hasHistory;
  final VoidCallback onReveal;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${question.number}. ${question.stemEn}',
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            for (final option in question.options)
              _OptionRow(
                option: option,
                correct: revealed && option.key == question.answerKey,
              ),
            const SizedBox(height: 6),
            if (!revealed)
              Wrap(
                spacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton.icon(
                    key: ValueKey('question-reveal-${question.number}'),
                    onPressed: onReveal,
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('查看答案'),
                  ),
                  if (hasHistory)
                    TextButton.icon(
                      key: ValueKey('question-chat-${question.number}'),
                      onPressed: onChat,
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: const Text('继续问 AI'),
                    ),
                ],
              )
            else ...[
              Row(
                children: [
                  Icon(
                    Icons.check_circle,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '答案：${question.answerKey}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _ExplanationBlock(question: question),
              const SizedBox(height: 2),
              TextButton.icon(
                key: ValueKey('question-chat-${question.number}'),
                onPressed: onChat,
                icon: const Icon(Icons.chat_bubble_outline),
                label: Text(hasHistory ? '继续问 AI' : '问 AI'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.option, required this.correct});

  final QuestionOption option;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = correct ? theme.colorScheme.onPrimaryContainer : null;
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: correct ? theme.colorScheme.primaryContainer : null,
        borderRadius: BorderRadius.circular(8),
        border: correct ? Border.all(color: theme.colorScheme.primary) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 22,
            child: Text(
              option.key,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: correct ? textColor : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              option.textEn,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.4,
                color: textColor,
              ),
            ),
          ),
          if (correct) ...[
            const SizedBox(width: 6),
            Icon(Icons.check, size: 18, color: theme.colorScheme.primary),
          ],
        ],
      ),
    );
  }
}

class _ExplanationBlock extends StatefulWidget {
  const _ExplanationBlock({required this.question});

  final Question question;

  @override
  State<_ExplanationBlock> createState() => _ExplanationBlockState();
}

class _ExplanationBlockState extends State<_ExplanationBlock> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final explanation = widget.question.explanation?.trim();
    if (explanation == null || explanation.isEmpty) {
      return Text(
        '资料解析缺失，可点「问 AI」让模型讲解。',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }
    final long = explanation.length > 600;
    final visible = long && !_expanded
        ? collapseExplanation(explanation)
        : explanation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '资料解析 · ${questionExplanationSourceLabel(widget.question.explanationSource)}',
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(visible, style: theme.textTheme.bodyMedium?.copyWith(height: 1.6)),
        if (long)
          TextButton(
            key: ValueKey(
              'question-explanation-toggle-${widget.question.number}',
            ),
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? '收起' : '展开全文'),
          ),
      ],
    );
  }
}
