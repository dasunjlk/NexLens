import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_spacing.dart';

class SuggestedQuestionPills extends StatelessWidget {
  final List<String> questions;
  final ValueChanged<String> onSelectQuestion;
  final bool enabled;

  const SuggestedQuestionPills({
    super.key,
    required this.questions,
    required this.onSelectQuestion,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        children: questions
            .map(
              (q) => OutlinedButton(
                onPressed: enabled ? () => onSelectQuestion(q) : null,
                style: OutlinedButton.styleFrom(
                  backgroundColor: colorScheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  side: BorderSide(color: colorScheme.outlineVariant),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                ),
                child: Text(
                  q,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
