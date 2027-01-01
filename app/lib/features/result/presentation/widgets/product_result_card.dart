import 'package:material_ui/material_ui.dart';

import '../../../../domain/pipeline/contracts.dart';
import '../../domain/mock_result_data.dart';

class ProductResultCard extends StatelessWidget {
  final MockProductData data;
  final UnifiedResult? result;

  const ProductResultCard({
    super.key,
    this.data = MockProductData.sample,
    this.result,
  });

  @override
  Widget build(BuildContext context) {
    final liveData = result == null
        ? data
        : MockProductData.fromResult(result!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Product Image Banner
        Container(
          height: 180,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Colors.amber.shade100,
            borderRadius: BorderRadius.circular(16),
          ),
          child: liveData.imageUrl?.isNotEmpty == true
              ? Image.network(
                  liveData.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _buildPlaceholderBanner(),
                )
              : _buildPlaceholderBanner(),
        ),
        const SizedBox(height: 16),

        // Product Title & Badges
        Text(
          liveData.title,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            liveData.isPublication ? 'Publication' : 'Packaged product',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade800,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          liveData.age.isNotEmpty && liveData.age != '-'
              ? '${liveData.provider} · ${liveData.age}'
              : liveData.provider,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        if (liveData.isStale) ...[
          const SizedBox(height: 6),
          const Text(
            'Showing cached information. This data may be outdated.',
            style: TextStyle(fontSize: 12, color: Colors.deepOrange),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          liveData.barcode.isNotEmpty
              ? '${liveData.brand} · ${liveData.barcode}'
              : liveData.brand,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),

        if (!liveData.isPublication) ...[
          // Nutrition Metrics (2x2 Grid on Mobile, 4-in-1 Row on Tablet)
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 500) {
                return Row(
                  children: [
                    Expanded(
                      child: _buildMetricBox('Energy', liveData.energyKcal),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: _buildMetricBox('Sugar', liveData.sugarG)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMetricBox('Protein', liveData.proteinG),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMetricBox('Sodium', liveData.sodiumG),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricBox('Energy', liveData.energyKcal),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricBox('Sugar', liveData.sugarG),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMetricBox('Protein', liveData.proteinG),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMetricBox('Sodium', liveData.sodiumG),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
        ],

        if (liveData.offers.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'OFFERS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 12),
                ...liveData.offers.map(
                  (offer) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          offer.storeName,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${offer.currency} ${offer.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

        if (liveData.prices.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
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
                    color: Colors.grey.shade600,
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
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          e.value,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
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

  Widget _buildMetricBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderBanner() {
    return Container(
      alignment: Alignment.center,
      child: Icon(
        Icons.inventory_2_outlined,
        size: 64,
        color: Colors.amber.shade800,
      ),
    );
  }
}
