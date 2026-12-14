import 'package:material_ui/material_ui.dart';

import '../../../../domain/pipeline/contracts.dart';

class UncertaintyDialog extends StatelessWidget {
  final List<RouterCandidate> candidates;
  final ValueChanged<RecognitionDomain> onDomainSelected;
  final VoidCallback onCancel;
  final VoidCallback? onGeneralDescription;
  final bool showGeneralFallback;

  const UncertaintyDialog({
    super.key,
    required this.candidates,
    required this.onDomainSelected,
    required this.onCancel,
    this.onGeneralDescription,
    this.showGeneralFallback = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.help_outline_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'What are we looking at?',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Domain confidence is low. Please choose the subject type:',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            ...candidates.map((candidate) {
              final confidencePct = (candidate.confidence * 100).toInt();
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                  ),
                  title: Text(
                    candidate.domain.wireValue
                        .replaceAll('_', ' ')
                        .toUpperCase(),
                  ),
                  subtitle: candidate.rationale != null
                      ? Text(candidate.rationale!)
                      : null,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$confidencePct%',
                      style: TextStyle(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  onTap: () => onDomainSelected(candidate.domain),
                ),
              );
            }),
            const SizedBox(height: 12),
            if (showGeneralFallback && onGeneralDescription != null) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onGeneralDescription,
                  child: const Text('Use general description'),
                ),
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onCancel,
                child: const Text('Cancel'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
