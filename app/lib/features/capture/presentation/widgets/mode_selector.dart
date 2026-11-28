import 'package:flutter/material.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../domain/capture_mode.dart';
import 'capture_colors.dart';

/// Shared mode pill selector. Horizontal in portrait; vertical in side panels.
class ModeSelector extends StatelessWidget {
  final CaptureMode activeMode;
  final ValueChanged<CaptureMode> onModeSelected;
  final Axis direction;
  final bool large;
  final bool compact;

  const ModeSelector({
    super.key,
    required this.activeMode,
    required this.onModeSelected,
    this.direction = Axis.horizontal,
    this.large = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final children = CaptureMode.values.map((mode) {
      final selected = mode == activeMode;
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: direction == Axis.horizontal ? (compact ? 1 : 2) : 0,
          vertical: direction == Axis.vertical ? (compact ? 1 : 2) : 0,
        ),
        child: Material(
          color: selected ? CaptureColors.pillSelected : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.medium),
          child: InkWell(
            onTap: () => onModeSelected(mode),
            borderRadius: BorderRadius.circular(AppRadii.medium),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: large
                    ? AppSpacing.md
                    : compact
                    ? AppSpacing.sm
                    : AppSpacing.sm + 4,
                vertical: large
                    ? AppSpacing.sm + 2
                    : compact
                    ? AppSpacing.xs
                    : AppSpacing.sm,
              ),
              child: Text(
                mode.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: large
                      ? 13
                      : compact
                      ? 11
                      : 12,
                  fontWeight: FontWeight.w700,
                  color: selected
                      ? CaptureColors.pillSelectedLabel
                      : CaptureColors.onSurfaceMuted,
                ),
              ),
            ),
          ),
        ),
      );
    }).toList();

    final content = direction == Axis.vertical
        ? Column(mainAxisSize: MainAxisSize.min, children: children)
        : Row(mainAxisSize: MainAxisSize.min, children: children);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: CaptureColors.pillTrack,
        borderRadius: BorderRadius.circular(AppRadii.large),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: direction == Axis.horizontal
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: content,
              )
            : content,
      ),
    );
  }
}

/// Back-compat alias used by older imports/tests.
typedef CaptureModePills = ModeSelector;
