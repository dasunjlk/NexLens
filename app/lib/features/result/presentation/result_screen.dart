import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/responsive_layout.dart';
import 'widgets/bottom_chat_bar.dart';
import 'widgets/equation_result_card.dart';
import 'widgets/flora_fauna_result_card.dart';
import 'widgets/food_result_card.dart';
import 'widgets/product_result_card.dart';
import 'widgets/result_top_bar.dart';
import 'widgets/text_result_card.dart';

enum ResultDomain { product, text, equation, food, flora }

class ResultScreen extends StatelessWidget {
  final ResultDomain domain;

  const ResultScreen({super.key, this.domain = ResultDomain.product});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: const ResultTopBar(),
      body: Column(
        children: [
          // Scrollable Domain Content Card
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ResponsiveLayout(
                mobile: _buildActiveDomainCard(),
                maxTabletWidth: 600,
              ),
            ),
          ),

          // Grounded Follow-up Chat Input Bar
          const BottomChatBar(),
        ],
      ),
    );
  }

  Widget _buildActiveDomainCard() {
    switch (domain) {
      case ResultDomain.product:
        return const ProductResultCard();
      case ResultDomain.text:
        return const TextResultCard();
      case ResultDomain.equation:
        return const EquationResultCard();
      case ResultDomain.food:
        return const FoodResultCard();
      case ResultDomain.flora:
        return const FloraFaunaResultCard();
    }
  }
}
