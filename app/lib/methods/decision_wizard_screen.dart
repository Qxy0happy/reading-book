import 'package:material_ui/material_ui.dart';

import '../bootstrap.dart';
import '../domain/models.dart';
import 'markdown_view.dart';

class DecisionWizardScreen extends StatefulWidget {
  const DecisionWizardScreen({
    super.key,
    required this.dependencies,
    required this.moduleKey,
    required this.moduleTitle,
  });

  final AppDependencies dependencies;
  final String moduleKey;
  final String moduleTitle;

  @override
  State<DecisionWizardScreen> createState() => _DecisionWizardScreenState();
}

class _DecisionWizardScreenState extends State<DecisionWizardScreen> {
  late final Future<DecisionWizard> _wizardFuture;
  WizardOption? _selected;

  @override
  void initState() {
    super.initState();
    _wizardFuture = widget.dependencies.contentRepository.loadDecisionWizard(
      widget.moduleKey,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('${widget.moduleTitle}决策向导')),
      body: FutureBuilder<DecisionWizard>(
        future: _wizardFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  '无法读取决策向导：${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final wizard = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Text(
                wizard.prompt,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '选择一个最接近你现在的情况，下方会立即给出下一步建议。',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              for (final option in wizard.options) ...[
                _WizardOptionTile(
                  key: ValueKey(
                    'wizard-option-${widget.moduleKey}-${option.ordinal}',
                  ),
                  option: option,
                  selected: _selected?.ordinal == option.ordinal,
                  onTap: () => setState(() => _selected = option),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 8),
              if (_selected == null)
                Text(
                  '请选择一项。',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                Card(
                  key: const ValueKey('wizard-result'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selected!.resultTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        MethodMarkdown(data: _selected!.resultBody),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _WizardOptionTile extends StatelessWidget {
  const _WizardOptionTile({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final WizardOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? accent : theme.dividerColor,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? accent : theme.colorScheme.onSurfaceVariant,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  option.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.4,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
