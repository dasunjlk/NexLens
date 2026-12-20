import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/domain_chip.dart';
import '../../../../domain/pipeline/contracts.dart';
import '../../domain/history_item.dart';

class HistoryItemCard extends StatelessWidget {
  const HistoryItemCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  final HistoryItem item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final domainColor = _domainColor(item.domain);
    final confidencePct = (item.confidence * 100).round();

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ThumbnailPreview(
                imagePath: item.imagePath,
                domain: item.domain,
                accentColor: domainColor,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DomainChip(
                          label: _domainLabel(item.domain),
                          color: domainColor,
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: _confidenceColor(item.confidence)
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(AppRadii.small),
                          ),
                          child: Text(
                            '$confidencePct%',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: _confidenceColor(item.confidence),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      item.displayTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _formatTimestamp(item.createdAt),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Delete capture',
                onPressed: onDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Color _domainColor(RecognitionDomain? domain) {
    return switch (domain) {
      RecognitionDomain.text => AppColors.textDomain,
      RecognitionDomain.packagedProduct => AppColors.productDomain,
      RecognitionDomain.preparedFood => AppColors.foodDomain,
      RecognitionDomain.floraFauna => AppColors.floraFaunaDomain,
      RecognitionDomain.equation => AppColors.equationDomain,
      null => AppColors.uncertainty,
    };
  }

  static String _domainLabel(RecognitionDomain? domain) {
    return switch (domain) {
      RecognitionDomain.text => 'Text',
      RecognitionDomain.packagedProduct => 'Product',
      RecognitionDomain.preparedFood => 'Food',
      RecognitionDomain.floraFauna => 'Flora & Fauna',
      RecognitionDomain.equation => 'Equation',
      null => 'Unresolved',
    };
  }

  static Color _confidenceColor(double confidence) {
    if (confidence >= 0.8) {
      return AppColors.highConfidence;
    }
    if (confidence >= 0.5) {
      return AppColors.mediumConfidence;
    }
    return AppColors.uncertainty;
  }

  static String _formatTimestamp(DateTime timestamp) {
    final local = timestamp.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(local.year, local.month, local.day);
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');

    if (date == today) {
      return 'Today, $hh:$mm';
    }
    if (date == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, $hh:$mm';
    }
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hh:$mm';
  }
}

class _ThumbnailPreview extends StatelessWidget {
  const _ThumbnailPreview({
    required this.imagePath,
    required this.domain,
    required this.accentColor,
  });

  final String imagePath;
  final RecognitionDomain? domain;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final file = imagePath.trim().isEmpty ? null : File(imagePath);
    final hasFile = file != null && file.existsSync();

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.small),
      child: SizedBox(
        width: 56,
        height: 56,
        child: hasFile
            ? Image.file(file, fit: BoxFit.cover)
            : ColoredBox(
                color: accentColor.withValues(alpha: 0.14),
                child: Icon(_domainIcon(domain), color: accentColor),
              ),
      ),
    );
  }

  static IconData _domainIcon(RecognitionDomain? domain) {
    return switch (domain) {
      RecognitionDomain.text => Icons.text_snippet_outlined,
      RecognitionDomain.packagedProduct => Icons.qr_code_2_outlined,
      RecognitionDomain.preparedFood => Icons.restaurant_outlined,
      RecognitionDomain.floraFauna => Icons.eco_outlined,
      RecognitionDomain.equation => Icons.functions_outlined,
      null => Icons.help_outline,
    };
  }
}
