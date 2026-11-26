import 'package:flutter/material.dart';

import '../theme/app_breakpoints.dart';

class ResponsiveLayout extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;

  const ResponsiveLayout({super.key, required this.mobile, this.tablet});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth > AppBreakpoints.compactMax &&
            tablet != null) {
          return tablet!;
        }
        return mobile;
      },
    );
  }
}
