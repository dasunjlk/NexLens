import 'package:material_ui/material_ui.dart';

import '../../domain/mock_result_data.dart';

class ProductResultCard extends StatelessWidget {
  final MockProductData data;

  const ProductResultCard({super.key, this.data = MockProductData.sample});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Product Image Banner
        Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.amber.shade100,
            borderRadius: BorderRadius.circular(16),
            image: const DecorationImage(
              image: AssetImage('assets/product_placeholder.png'),
              fit: BoxFit.cover,
              onError: _handleImageError,
            ),
          ),
          child: Container(
            alignment: Alignment.center,
            child: Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: Colors.amber.shade800,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Product Title & Badges
        Text(
          data.title,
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
            'Packaged product',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade800,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${data.provider} · ${data.age}',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        const SizedBox(height: 4),
        Text(
          '${data.brand} · ${data.barcode}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),

        // Nutrition Metrics (2x2 Grid on Mobile, 4-in-1 Row on Tablet)
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 500) {
              return Row(
                children: [
                  Expanded(child: _buildMetricBox('Energy', data.energyKcal)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildMetricBox('Sugar', data.sugarG)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildMetricBox('Protein', data.proteinG)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildMetricBox('Sodium', data.sodiumG)),
                ],
              );
            }
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _buildMetricBox('Energy', data.energyKcal)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildMetricBox('Sugar', data.sugarG)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _buildMetricBox('Protein', data.proteinG)),
                    const SizedBox(width: 12),
                    Expanded(child: _buildMetricBox('Sodium', data.sodiumG)),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),

        // Where To Buy Section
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
              ...data.prices.entries.map(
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

  static void _handleImageError(Object error, StackTrace? stackTrace) {}
}
