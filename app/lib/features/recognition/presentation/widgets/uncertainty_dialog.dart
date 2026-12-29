import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../domain/pipeline/contracts.dart';

class _DomainDisplayMeta {
  final String label;
  final String description;
  final IconData icon;
  final Color color;

  const _DomainDisplayMeta({
    required this.label,
    required this.description,
    required this.icon,
    required this.color,
  });
}

const Map<RecognitionDomain, _DomainDisplayMeta> _domainMetaMap = {
  RecognitionDomain.text: _DomainDisplayMeta(
    label: 'Text',
    description: 'Printed notes, documents, signs',
    icon: Icons.text_fields_rounded,
    color: AppColors.textDomain,
  ),
  RecognitionDomain.packagedProduct: _DomainDisplayMeta(
    label: 'Packaged Product',
    description: 'Barcodes, groceries, books',
    icon: Icons.inventory_2_outlined,
    color: AppColors.productDomain,
  ),
  RecognitionDomain.preparedFood: _DomainDisplayMeta(
    label: 'Prepared Food',
    description: 'Plated dishes, meals, recipes',
    icon: Icons.restaurant_outlined,
    color: AppColors.foodDomain,
  ),
  RecognitionDomain.floraFauna: _DomainDisplayMeta(
    label: 'Flora & Fauna',
    description: 'Plants, flowers, animals',
    icon: Icons.eco_outlined,
    color: AppColors.floraFaunaDomain,
  ),
  RecognitionDomain.equation: _DomainDisplayMeta(
    label: 'Equation',
    description: 'Printed math expressions',
    icon: Icons.functions_rounded,
    color: AppColors.equationDomain,
  ),
};

/// Modal bottom sheet prompting the user to pick a recognition domain when
/// router confidence is below threshold or ambiguous (T034; design.md §5.3).
class UncertaintyDialog extends StatefulWidget {
  final List<RouterCandidate> candidates;
  final ValueChanged<RecognitionDomain> onDomainSelected;
  final VoidCallback onCancel;
  final VoidCallback? onGeneralDescription;
  final bool showGeneralFallback;
  final String? reason;
  final String? title;
  final String? subtitle;
  final Set<RecognitionDomain> unavailableDomains;

  const UncertaintyDialog({
    super.key,
    required this.candidates,
    required this.onDomainSelected,
    required this.onCancel,
    this.onGeneralDescription,
    this.showGeneralFallback = false,
    this.reason,
    this.title,
    this.subtitle,
    this.unavailableDomains = const {
      RecognitionDomain.preparedFood,
      RecognitionDomain.floraFauna,
    },
  });

  @override
  State<UncertaintyDialog> createState() => _UncertaintyDialogState();
}

class _UncertaintyDialogState extends State<UncertaintyDialog> {
  bool _showAllDomains = false;
  bool _actionTaken = false;

  void _handleDomainSelected(RecognitionDomain domain) {
    if (_actionTaken) return;
    setState(() {
      _actionTaken = true;
    });
    widget.onDomainSelected(domain);
  }

  void _handleGeneralDescription() {
    if (_actionTaken || widget.onGeneralDescription == null) return;
    setState(() {
      _actionTaken = true;
    });
    widget.onGeneralDescription!();
  }

  void _handleCancel() {
    if (_actionTaken) return;
    setState(() {
      _actionTaken = true;
    });
    widget.onCancel();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final candidateDomains = widget.candidates.map((c) => c.domain).toSet();
    final otherDomains = RecognitionDomain.values
        .where((domain) => !candidateDomains.contains(domain))
        .toList(growable: false);
    final hasCandidates = widget.candidates.isNotEmpty;

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.contentMaxWidth,
          ),
          child: Material(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.large + 8),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm + 4,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      const Icon(
                        Icons.help_outline_rounded,
                        color: AppColors.uncertainty,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          widget.title ?? 'What are we looking at?',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  Text(
                    widget.subtitle ?? _subtitleText(hasCandidates),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (hasCandidates) ...[
                    ...widget.candidates.map((candidate) {
                      final meta = _domainMetaMap[candidate.domain]!;
                      final isUnavailable = widget.unavailableDomains.contains(
                        candidate.domain,
                      );
                      final confidencePct = (candidate.confidence * 100)
                          .round();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppRadii.medium,
                            ),
                            side: BorderSide(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: meta.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(
                                AppRadii.small + 2,
                              ),
                            ),
                            child: Icon(meta.icon, color: meta.color, size: 22),
                          ),
                          title: Text(
                            isUnavailable
                                ? '${meta.label} (Coming soon)'
                                : meta.label,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            isUnavailable
                                ? 'Available in an upcoming update.'
                                : _formatRationale(candidate.rationale, meta),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: meta.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(
                                AppRadii.small,
                              ),
                            ),
                            child: Text(
                              '$confidencePct%',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: meta.color,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          onTap: _actionTaken || isUnavailable
                              ? null
                              : () => _handleDomainSelected(candidate.domain),
                        ),
                      );
                    }),
                  ] else ...[
                    _DomainGrid(
                      domains: RecognitionDomain.values,
                      unavailableDomains: widget.unavailableDomains,
                      onDomainSelected: _actionTaken
                          ? null
                          : _handleDomainSelected,
                    ),
                  ],
                  if (hasCandidates && otherDomains.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    InkWell(
                      borderRadius: BorderRadius.circular(AppRadii.small),
                      onTap: () {
                        setState(() {
                          _showAllDomains = !_showAllDomains;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs + 2,
                        ),
                        child: Row(
                          children: [
                            Text(
                              _showAllDomains
                                  ? 'Hide other domains'
                                  : 'Choose another domain',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              _showAllDomains
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              size: 20,
                              color: theme.colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_showAllDomains) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _DomainGrid(
                        domains: otherDomains,
                        unavailableDomains: widget.unavailableDomains,
                        onDomainSelected: _actionTaken
                            ? null
                            : _handleDomainSelected,
                      ),
                    ],
                  ],
                  const SizedBox(height: AppSpacing.md),
                  if (widget.showGeneralFallback &&
                      widget.onGeneralDescription != null) ...[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _actionTaken
                            ? null
                            : _handleGeneralDescription,
                        icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                        label: const Text('Use general description'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: _actionTaken ? null : _handleCancel,
                      child: const Text('Cancel'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatRationale(String? raw, _DomainDisplayMeta meta) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return meta.description;
    }
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('unverified_barcode')) {
      return 'Possible barcode detected (checksum not verified).';
    }
    if (lower.startsWith('valid_barcode') || lower == 'barcode_hint') {
      return 'Possible barcode detected.';
    }
    if (lower == 'ocr_math_symbols' || lower == 'math_symbols') {
      return 'Mathematical symbols detected in the image.';
    }
    if (lower == 'ocr_text_detected' || lower == 'text_hint') {
      return 'Printed text detected in the image.';
    }
    if (lower == 'vision_classifier') {
      return 'Suggested from visual features.';
    }
    // Never leak internal underscore/colon wire tags directly to users.
    if (trimmed.contains('_') || trimmed.contains(':')) {
      return meta.description;
    }
    return trimmed;
  }

  String _subtitleText(bool hasCandidates) {
    if (!hasCandidates) {
      return 'No domain matched automatically. Pick a subject type or use a general description:';
    }
    if (widget.reason == 'ambiguous_margin') {
      return 'Multiple subject types look plausible. Confirm the best match:';
    }
    return 'Domain confidence is low. Please choose the subject type:';
  }
}

class _DomainGrid extends StatelessWidget {
  final List<RecognitionDomain> domains;
  final Set<RecognitionDomain> unavailableDomains;
  final ValueChanged<RecognitionDomain>? onDomainSelected;

  const _DomainGrid({
    required this.domains,
    required this.unavailableDomains,
    required this.onDomainSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: domains
          .map((domain) {
            final meta = _domainMetaMap[domain]!;
            final isUnavailable = unavailableDomains.contains(domain);
            return ActionChip(
              avatar: Icon(
                meta.icon,
                size: 18,
                color: isUnavailable
                    ? theme.colorScheme.onSurfaceVariant
                    : meta.color,
              ),
              label: Text(
                isUnavailable ? '${meta.label} (Coming soon)' : meta.label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: isUnavailable
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.colorScheme.onSurface,
                ),
              ),
              side: BorderSide(
                color: isUnavailable
                    ? theme.colorScheme.outlineVariant
                    : meta.color.withValues(alpha: 0.4),
              ),
              backgroundColor: isUnavailable
                  ? theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.4,
                    )
                  : meta.color.withValues(alpha: 0.08),
              onPressed: onDomainSelected == null || isUnavailable
                  ? null
                  : () => onDomainSelected!(domain),
            );
          })
          .toList(growable: false),
    );
  }
}
