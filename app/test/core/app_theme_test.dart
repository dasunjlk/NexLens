import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

  test('AppBreakpoints width classes follow Material 3 bands', () {
    expect(AppBreakpoints.widthClassOf(599), WindowWidthClass.compact);
    expect(AppBreakpoints.widthClassOf(599.5), WindowWidthClass.compact);
    expect(AppBreakpoints.widthClassOf(600), WindowWidthClass.medium);
    expect(AppBreakpoints.widthClassOf(839), WindowWidthClass.medium);
    expect(AppBreakpoints.widthClassOf(839.5), WindowWidthClass.medium);
    expect(AppBreakpoints.widthClassOf(840), WindowWidthClass.expanded);
    expect(AppBreakpoints.isCompactWidth(599.5), isTrue);
    expect(AppBreakpoints.isCompactWidth(600), isFalse);
    expect(AppBreakpoints.isExpandedWidth(839.5), isFalse);
    expect(AppBreakpoints.isExpandedWidth(840), isTrue);
  });

  test('resolveCaptureLayout follows orientation only', () {
    expect(
      resolveCaptureLayout(Orientation.portrait),
      CaptureLayoutKind.portrait,
    );
    expect(
      resolveCaptureLayout(Orientation.landscape),
      CaptureLayoutKind.landscape,
    );
  });

  testWidgets('AppBreakpoints detects compact vs tablet viewports', (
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
            expect(AppBreakpoints.isCompact(context), isTrue);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  });

  testWidgets('AppBreakpoints detects medium viewport', (tester) async {
    tester.view.physicalSize = const Size(600, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            expect(AppBreakpoints.isPhone(context), isFalse);
            expect(AppBreakpoints.isTablet(context), isTrue);
            expect(AppBreakpoints.isMedium(context), isTrue);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  });
}
