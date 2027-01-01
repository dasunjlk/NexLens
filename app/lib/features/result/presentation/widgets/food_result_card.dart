import 'package:material_ui/material_ui.dart';

import '../../domain/mock_result_data.dart';
import 'result_empty_state.dart';

class FoodResultCard extends StatelessWidget {
  final MockFoodData? data;

  const FoodResultCard({super.key, this.data});

  @override
  Widget build(BuildContext context) {
    final data = this.data;
    if (data == null) {
      return const ResultEmptyState();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Food Image Banner
        Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.deepOrange.shade100,
            borderRadius: BorderRadius.circular(16),
            image: const DecorationImage(
              image: AssetImage('assets/food_placeholder.png'),
              fit: BoxFit.cover,
              onError: _handleImageError,
            ),
          ),
          child: Container(
            alignment: Alignment.center,
            child: Icon(
              Icons.restaurant,
              size: 64,
              color: Colors.deepOrange.shade800,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Title & Domain Badge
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
            data.domainLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade800,
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Alternatives Section
        Text(
          'ALTERNATIVES',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: data.alternatives
              .map(
                (alt) => Chip(
                  label: Text(alt, style: const TextStyle(fontSize: 13)),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 16),

        // Estimated Ingredients Section
        Text(
          'ESTIMATED INGREDIENTS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: data.estimatedIngredients
              .map(
                (ing) => Chip(
                  label: Text(ing, style: const TextStyle(fontSize: 13)),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 20),

        Text(
          'ESTIMATED NUTRITION',
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: 8),
        ...data.nutrition.entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(entry.key),
                Text(
                  entry.value,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Recipe Expansion Box
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Estimated recipe',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade800,
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down,
                size: 20,
                color: Colors.grey,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static void _handleImageError(Object error, StackTrace? stackTrace) {}
}
