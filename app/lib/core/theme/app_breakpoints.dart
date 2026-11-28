import 'package:flutter/material.dart';

/// Material 3 window size classes and helpers for NexLens layouts.
///
/// Width bands follow M3 guidance:
/// - compact: width < 600
/// - medium: 600 ≤ width < 840
/// - expanded: width ≥ 840
///
/// Orientation is used only to arrange chrome, not to invent device types.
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

/// Capture-specific layout resolved from viewport width + orientation.
enum CaptureLayoutKind {
  phonePortrait,
  phoneLandscape,
  tabletPortrait,
  tabletLandscape,
}

CaptureLayoutKind resolveCaptureLayout(Size size, {Orientation? orientation}) {
  final widthClass = AppBreakpoints.widthClassOf(size.width);
  final isLandscape = orientation == null
      ? size.width > size.height
      : orientation == Orientation.landscape;

  if (!isLandscape) {
    return widthClass == WindowWidthClass.compact
        ? CaptureLayoutKind.phonePortrait
        : CaptureLayoutKind.tabletPortrait;
  }

  // Landscape: keep phone-style side controls for compact/medium widths
  // (e.g. 800×360); use the wider tablet panel for expanded widths.
  return widthClass == WindowWidthClass.expanded
      ? CaptureLayoutKind.tabletLandscape
      : CaptureLayoutKind.phoneLandscape;
}
