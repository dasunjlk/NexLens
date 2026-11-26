import 'package:flutter/material.dart';

abstract class AppBreakpoints {
  static const double compactMax = 599.0;
  static const double mediumMax = 839.0;

  static bool isPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= compactMax;

  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width > compactMax;
}
