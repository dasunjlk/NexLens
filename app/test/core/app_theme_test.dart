import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/core/theme/app_breakpoints.dart';
import 'package:nexlens/core/theme/app_colors.dart';
import 'package:nexlens/core/theme/app_theme.dart';

void main() {
  test('AppTheme lightTheme configuration', () {
    final theme = AppTheme.lightTheme;
    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.secondary, AppColors.secondary);
    expect(theme.colorScheme.error, AppColors.error);
  });

  test('AppTheme darkTheme configuration', () {
    final theme = AppTheme.darkTheme;
    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.secondary, AppColors.secondary);
    expect(theme.colorScheme.error, AppColors.error);
  });

  testWidgets('AppBreakpoints detects phone vs tablet viewports', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(599, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            expect(AppBreakpoints.isPhone(context), isTrue);
            expect(AppBreakpoints.isTablet(context), isFalse);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  });

  testWidgets('AppBreakpoints detects tablet viewport', (tester) async {
    tester.view.physicalSize = const Size(600, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            expect(AppBreakpoints.isPhone(context), isFalse);
            expect(AppBreakpoints.isTablet(context), isTrue);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  });

  testWidgets(
    'AppBreakpoints keeps phone form factor in landscape widths over 600',
    (tester) async {
      tester.view.physicalSize = const Size(800, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              expect(AppBreakpoints.isPhone(context), isTrue);
              expect(AppBreakpoints.isLandscape(context), isTrue);
              expect(AppBreakpoints.isTablet(context), isFalse);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    },
  );
}
