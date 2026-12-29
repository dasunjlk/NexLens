import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/error_message_mapper.dart';
import '../../../core/widgets/responsive_layout.dart';
import '../../../domain/pipeline/contracts.dart';
import '../../recognition/presentation/widgets/uncertainty_dialog.dart';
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
  final String? imagePath;
  final Future<UnifiedResult> Function(String edited)? onEditEquation;
  final Future<UnifiedResult?> Function(RecognitionDomain domain)?
  onSwitchDomain;

  const ResultScreen({
    super.key,
    this.domain = ResultDomain.product,
    this.result,
    this.imagePath,
    this.onEditEquation,
    this.onSwitchDomain,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  UnifiedResult? _currentResult;
  bool _isSolvingEquation = false;
  bool _isSwitchingDomain = false;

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

  Future<void> _openDomainSwitcher() async {
    if (_isSwitchingDomain) {
      return;
    }

    var handled = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => UncertaintyDialog(
        candidates: const [],
        showGeneralFallback: false,
        title: 'Wrong type? Switch domain',
        subtitle: 'Choose the domain to re-run recognition.',
        onDomainSelected: (domain) {
          if (handled) return;
          handled = true;
          Navigator.pop(sheetContext);
          _handleSwitchDomain(domain);
        },
        onCancel: () {
          if (handled) return;
          handled = true;
          Navigator.pop(sheetContext);
        },
      ),
    );
  }

  Future<void> _handleSwitchDomain(RecognitionDomain domain) async {
    if (_isSwitchingDomain) {
      return;
    }

    setState(() {
      _isSwitchingDomain = true;
    });

    try {
      UnifiedResult? updated;
      String? errorMessage;

      if (widget.onSwitchDomain != null) {
        updated = await widget.onSwitchDomain!(domain);
      } else {
        final container = ProviderScope.containerOf(context, listen: false);
        final effectiveImagePath =
            widget.imagePath ??
            container.read(recognitionProvider).capturedImagePath;
        if (effectiveImagePath == null || effectiveImagePath.trim().isEmpty) {
          if (!mounted) return;
          setState(() {
            _isSwitchingDomain = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Original image is unavailable for re-recognition.',
              ),
            ),
          );
          return;
        }

        await container
            .read(recognitionProvider.notifier)
            .recognizeImage(effectiveImagePath, overrideDomain: domain);
        final recognitionState = container.read(recognitionProvider);
        updated = recognitionState.activeResult;
        errorMessage = recognitionState.errorMessage;
      }

      if (!mounted) {
        return;
      }

      setState(() {
        if (updated != null) {
          _currentResult = updated;
        }
        _isSwitchingDomain = false;
      });

      if (errorMessage != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(errorMessage)));
      }
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isSwitchingDomain = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorMessageMapper.toRecognitionMessage(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canSwitchDomain =
        widget.onSwitchDomain != null ||
        widget.imagePath != null ||
        _currentResult != null;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: ResultTopBar(
        onSwitchDomain: canSwitchDomain ? _openDomainSwitcher : null,
        isSwitchingDomain: _isSwitchingDomain,
      ),
      body: Column(
        children: [
          if (_isSwitchingDomain)
            const LinearProgressIndicator(
              key: Key('result-switching-domain-indicator'),
            ),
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
