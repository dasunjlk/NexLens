// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import '../theme/app_spacing.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final double? maxContentWidth;

  const AppCard({
    super.key,
    required this.child,
    this.maxContentWidth = 720.0,
  });

  @override
  Widget build(BuildContext context) {
    Widget cardChild = Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.medium),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: child,
      ),
    );

    if (maxContentWidth != null) {
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth!),
          child: cardChild,
        ),
      );
    }
    return cardChild;
  }
}
