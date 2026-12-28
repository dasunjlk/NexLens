import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_message_mapper.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../domain/pipeline/contracts.dart';
import '../../recognition/providers/recognition_provider.dart';
import 'widgets/bottom_chat_bar.dart';
import 'widgets/equation_result_card.dart';
import 'widgets/flora_fauna_result_card.dart';
import 'widgets/food_result_card.dart';
import 'widgets/product_result_card.dart';
import 'widgets/result_top_bar.dart';
import 'widgets/text_result_card.dart';

enum ResultDomain { product, text, equation, food, flora }

class ResultScreen extends StatefulWidget {
  final ResultDomain domain;
  final UnifiedResult? result;
  final Future<UnifiedResult> Function(String edited)? onEditEquation;

  const ResultScreen({
    super.key,
    this.domain = ResultDomain.product,
    this.result,
    this.onEditEquation,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  UnifiedResult? _currentResult;
  bool _isSolvingEquation = false;

  @override
  void initState() {
    super.initState();
    _currentResult = widget.result;
  }

  @override
  void didUpdateWidget(covariant ResultScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.result != oldWidget.result) {
      _currentResult = widget.result;
    }
  }

  Future<void> _handleEditEquation(String edited) async {
    if (_isSolvingEquation) {
      return;
    }

    setState(() {
      _isSolvingEquation = true;
    });

    try {
      final Future<UnifiedResult> Function(String) solver;
      if (widget.onEditEquation != null) {
        solver = widget.onEditEquation!;
      } else {
        final container = ProviderScope.containerOf(context, listen: false);
        solver = container
            .read(recognitionProvider.notifier)
            .solveEditedEquation;
      }

      final updated = await solver(edited);
      if (!mounted) {
        return;
      }
      setState(() {
        _currentResult = updated;
        _isSolvingEquation = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSolvingEquation = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorMessageMapper.toRecognitionMessage(e))),
      );
    }
  }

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
    final activeResult = _currentResult;
    final activeDomain = activeResult?.domain;
    if (activeDomain != null) {
      switch (activeDomain) {
        case RecognitionDomain.text:
          return TextResultCard(result: activeResult);
        case RecognitionDomain.equation:
          return EquationResultCard(
            result: activeResult,
            isSolving: _isSolvingEquation,
            onEditExpression: _handleEditEquation,
          );
        case RecognitionDomain.packagedProduct:
          return ProductResultCard(result: activeResult);
        case RecognitionDomain.preparedFood:
          return const FoodResultCard();
        case RecognitionDomain.floraFauna:
          return const FloraFaunaResultCard();
      }
    }

    switch (widget.domain) {
      case ResultDomain.product:
        return const ProductResultCard();
      case ResultDomain.text:
        return const TextResultCard();
      case ResultDomain.equation:
        return EquationResultCard(
          isSolving: _isSolvingEquation,
          onEditExpression: _handleEditEquation,
        );
      case ResultDomain.food:
        return const FoodResultCard();
      case ResultDomain.flora:
        return const FloraFaunaResultCard();
    }
  }
}
