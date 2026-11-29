import 'package:material_ui/material_ui.dart';

/// Material 3 window size classes and helpers for NexLens layouts.
///
/// Width bands follow M3 guidance:
/// - compact: width < 600
/// - medium: 600 ≤ width < 840
/// - expanded: width ≥ 840
///
/// Capture layout follows orientation; width classes only guide sizing.
abstract class AppBreakpoints {
  static const double compactMax = 600.0;
  static const double mediumMax = 840.0;
  static const double contentMaxWidth = 840.0;

  static WindowWidthClass widthClassOf(double width) {
    if (width < compactMax) return WindowWidthClass.compact;
    if (width < mediumMax) return WindowWidthClass.medium;
    return WindowWidthClass.expanded;
  }

  static WindowWidthClass widthClassFor(BuildContext context) =>
      widthClassOf(MediaQuery.sizeOf(context).width);

  static bool isCompact(BuildContext context) =>
      widthClassFor(context) == WindowWidthClass.compact;

  static bool isMedium(BuildContext context) =>
      widthClassFor(context) == WindowWidthClass.medium;

  static bool isExpanded(BuildContext context) =>
      widthClassFor(context) == WindowWidthClass.expanded;

  /// Legacy helpers used by shared widgets / older screens.
  static bool isPhone(BuildContext context) => isCompact(context);

  static bool isTablet(BuildContext context) => !isCompact(context);

  static bool isCompactWidth(double width) => width < compactMax;

  static bool isExpandedWidth(double width) => width >= mediumMax;

  static bool isLandscape(BuildContext context) =>
      MediaQuery.orientationOf(context) == Orientation.landscape;
}

enum WindowWidthClass { compact, medium, expanded }

/// Capture layout resolved from orientation only.
enum CaptureLayoutKind { portrait, landscape }

CaptureLayoutKind resolveCaptureLayout(Orientation orientation) =>
    orientation == Orientation.portrait
    ? CaptureLayoutKind.portrait
    : CaptureLayoutKind.landscape;
