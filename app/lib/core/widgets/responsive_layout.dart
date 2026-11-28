import 'package:flutter/material.dart';

import '../theme/app_breakpoints.dart';

/// Picks a compact or expanded child from available constraints via
/// [LayoutBuilder].
///
/// Form factor uses the constraint shortest side (see [AppBreakpoints]) so
/// phone landscape does not jump to the tablet shell. When [tablet] is null
/// on an expanded viewport, the [mobile] child is centered and capped at
/// [maxTabletWidth].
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
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        if (AppBreakpoints.isExpandedSize(size)) {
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
