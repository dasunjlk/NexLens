import 'package:material_ui/material_ui.dart';

import '../../../../domain/pipeline/contracts.dart';
import '../../domain/mock_result_data.dart';
import 'result_empty_state.dart';

class ProductResultCard extends StatelessWidget {
  final MockProductData? data;
  final UnifiedResult? result;

  const ProductResultCard({super.key, this.data, this.result});

  @override
  Widget build(BuildContext context) {
    final liveData = result != null
        ? MockProductData.fromResult(result!)
        : data;
    if (liveData == null) {
      return const ResultEmptyState();
    }
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Product Image Banner
        Container(
          height: 180,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: liveData.imageUrl?.isNotEmpty == true
              ? Image.network(
                  liveData.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      _buildPlaceholderBanner(colorScheme),
                )
              : _buildPlaceholderBanner(colorScheme),
        ),
        const SizedBox(height: 16),

        // Product Title & Badges
        Text(
          liveData.title,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            liveData.isPublication ? 'Publication' : 'Packaged product',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          liveData.age.isNotEmpty && liveData.age != '-'
              ? '${liveData.provider} · ${liveData.age}'
              : liveData.provider,
          style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
        ),
        if (liveData.isStale) ...[
          const SizedBox(height: 6),
          Text(
            'Showing cached information. This data may be outdated.',
            style: TextStyle(fontSize: 12, color: colorScheme.error),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          liveData.barcode.isNotEmpty
              ? '${liveData.brand} · ${liveData.barcode}'
              : liveData.brand,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 20),

        if (liveData.isPublication &&
            (liveData.publisher?.isNotEmpty ?? false)) ...[
          _buildInfoSection(colorScheme, 'PUBLISHER', liveData.publisher!),
          const SizedBox(height: 20),
        ],

        if (!liveData.isPublication) ...[
          // Nutrition Metrics (2x2 Grid on Mobile, 4-in-1 Row on Tablet)
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 500) {
                return Row(
                  children: [
                    Expanded(
                      child: _buildMetricBox(
                        colorScheme,
                        'Energy',
                        liveData.energyKcal,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMetricBox(
                        colorScheme,
                        'Sugar',
                        liveData.sugarG,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMetricBox(
                        colorScheme,
                        'Protein',
                        liveData.proteinG,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMetricBox(
                        colorScheme,
                        'Sodium',
                        liveData.sodiumG,
                      ),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricBox(
                          colorScheme,
                          'Energy',
                          liveData.energyKcal,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricBox(
                          colorScheme,
                          'Sugar',
                          liveData.sugarG,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricBox(
                          colorScheme,
                          'Protein',
                          liveData.proteinG,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricBox(
                          colorScheme,
                          'Sodium',
                          liveData.sodiumG,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          if (liveData.ingredients?.isNotEmpty ?? false) ...[
            _buildInfoSection(
              colorScheme,
              'INGREDIENTS',
              liveData.ingredients!,
            ),
            const SizedBox(height: 24),
          ],
        ],

        if (liveData.prices.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WHERE TO BUY',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                ...liveData.prices.entries.map(
                  (e) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          e.key,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          e.value,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildInfoSection(
    ColorScheme colorScheme,
    String heading,
    String content,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricBox(ColorScheme colorScheme, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderBanner(ColorScheme colorScheme) {
    return Container(
      alignment: Alignment.center,
      child: Icon(
        Icons.inventory_2_outlined,
        size: 64,
        color: colorScheme.onSecondaryContainer,
      ),
    );
  }
}
