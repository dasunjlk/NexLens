import 'package:material_ui/material_ui.dart';

import '../../domain/mock_result_data.dart';
import 'result_empty_state.dart';

class FloraFaunaResultCard extends StatelessWidget {
  final MockFloraData? data;

  const FloraFaunaResultCard({super.key, this.data});

  @override
  Widget build(BuildContext context) {
    final data = this.data;
    if (data == null) {
      return const ResultEmptyState();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top Plant Image Banner
        Container(
          height: 180,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.green.shade100,
            borderRadius: BorderRadius.circular(16),
            image: const DecorationImage(
              image: AssetImage('assets/flora_placeholder.png'),
              fit: BoxFit.cover,
              onError: _handleImageError,
            ),
          ),
          child: Container(
            alignment: Alignment.center,
            child: Icon(Icons.eco, size: 64, color: Colors.green.shade800),
          ),
        ),
        const SizedBox(height: 16),

        // Header Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${data.domainLabel}  ·  ${data.provider}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade800,
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Blue Info Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFEBF3FF), // Light blue banner
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            'Top matches shown.',
            style: TextStyle(
              color: Color(0xFF2563EB),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 16),

        Text(data.taxonomy, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 12),

        // Species Progress Matches List
        ...data.speciesMatches.map((m) {
          final name = m['name'] as String;
          final pct = m['percentage'] as double;
          final pctText = m['percentText'] as String;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    Text(
                      pctText,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: pct,
                    minHeight: 6,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF5B4DFB), // Purple match bar from Figma
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 12),

        // Care & Caution Text Note
        Text(
          data.careNote,
          style: TextStyle(
            fontSize: 12,
            height: 1.4,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  static void _handleImageError(Object error, StackTrace? stackTrace) {}
}
