import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../domain/pipeline/contracts.dart';
import '../../domain/mock_result_data.dart';
import 'result_empty_state.dart';

class EquationResultCard extends StatelessWidget {
  final MockEquationData? data;
  final UnifiedResult? result;
  final FutureOr<void> Function(String edited)? onEditExpression;
  final bool isSolving;

  const EquationResultCard({
    super.key,
    this.data,
    this.result,
    this.onEditExpression,
    this.isSolving = false,
  });

  Future<void> _showEditDialog(
    BuildContext context,
    String initialExpression,
  ) async {
    final edited = await showDialog<String>(
      context: context,
      builder: (dialogContext) =>
          _EquationEditDialog(initialExpression: initialExpression),
    );

    if (edited != null && edited.isNotEmpty) {
      await onEditExpression?.call(edited);
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveData = result != null
        ? MockEquationData.fromResult(result!)
        : data;
    if (liveData == null) {
      return const ResultEmptyState();
    }
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final outlineColor = colorScheme.outlineVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header Chip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${liveData.domainLabel}  ·  ${liveData.provider}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Recognized Math Expression Container
        Container(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          width: double.infinity,
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: outlineColor),
          ),
          child: Column(
            children: [
              Text(
                'We read',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                liveData.expression,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'serif',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('equation-edit-button'),
                onPressed: isSolving
                    ? null
                    : () => _showEditDialog(context, liveData.expression),
                icon: isSolving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: colorScheme.onSurface,
                      ),
                label: Text(
                  isSolving ? 'Solving...' : 'Edit',
                  style: TextStyle(color: colorScheme.onSurface, fontSize: 13),
                ),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  side: BorderSide(color: outlineColor),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Primary Solve CTA Button
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.primary, // Purple primary accent
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: Text(
              'Looks right — Solve',
              style: TextStyle(
                color: colorScheme.onPrimary,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Solution Steps List
        Text(
          'Solution',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        ...liveData.solutionSteps.map(
          (s) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: outlineColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s['step'] ?? '',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if ((s['detail'] ?? '').isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          s['detail']!,
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if ((s['math'] ?? '').isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      s['math']!,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Final Answer Box
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer, // Soft purple answer box
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Answer',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  liveData.answer,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EquationEditDialog extends StatefulWidget {
  final String initialExpression;

  const _EquationEditDialog({required this.initialExpression});

  @override
  State<_EquationEditDialog> createState() => _EquationEditDialogState();
}

class _EquationEditDialogState extends State<_EquationEditDialog> {
  late final TextEditingController _controller;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialExpression);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _validationError = 'Please enter an expression.';
      });
      return;
    }
    Navigator.pop(context, trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit expression'),
      content: TextField(
        key: const Key('equation-edit-input'),
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'Expression',
          hintText: 'e.g. 3x + 3 = 9',
          errorText: _validationError,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('equation-edit-submit'),
          onPressed: _submit,
          child: const Text('Solve'),
        ),
      ],
    );
  }
}
