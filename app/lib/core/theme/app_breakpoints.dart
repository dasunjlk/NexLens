import 'package:flutter/material.dart';

/// Viewport breakpoints for NexLens layouts.
///
/// **Form factor** (compact phone vs expanded tablet) uses the viewport
/// [Size.shortestSide] so a phone stays compact when rotated into landscape
/// (where width alone often exceeds 600). Within a form factor, use
/// [isLandscape] / [OrientationBuilder] only to arrange chrome.
abstract class AppBreakpoints {
  /// Maximum shortest-side (logical px) treated as a compact / phone layout.
  static const double compactMax = 599.0;

  /// Upper bound of the medium width band (for future content density).
  static const double mediumMax = 839.0;

  /// Default max content width when centering compact layouts on large screens.
  static const double contentMaxWidth = 840.0;

  static bool isPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).shortestSide <= compactMax;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).shortestSide > compactMax;

  static bool isCompactSize(Size size) => size.shortestSide <= compactMax;

  static bool isExpandedSize(Size size) => size.shortestSide > compactMax;

  static bool isLandscape(BuildContext context) =>
      MediaQuery.orientationOf(context) == Orientation.landscape;
}
