import 'package:material_ui/material_ui.dart';

import '../theme/app_breakpoints.dart';

/// Picks a compact or expanded child from available width via [LayoutBuilder].
///
/// Uses Material 3 width classes: compact (<600) vs medium/expanded (≥600).
/// When [tablet] is null on a non-compact viewport, the [mobile] child is
/// centered and capped at [maxTabletWidth].
class ResponsiveLayout extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final double maxTabletWidth;

  const ResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.maxTabletWidth = AppBreakpoints.contentMaxWidth,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!AppBreakpoints.isCompactWidth(constraints.maxWidth)) {
          if (tablet != null) {
            return tablet!;
          }
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxTabletWidth),
              child: mobile,
            ),
          );
        }
        return mobile;
      },
    );
  }
}
