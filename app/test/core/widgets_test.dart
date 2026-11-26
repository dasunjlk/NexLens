// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nexlens/core/widgets/app_button.dart';
import 'package:nexlens/core/widgets/app_card.dart';
import 'package:nexlens/core/widgets/domain_chip.dart';
import 'package:nexlens/core/widgets/responsive_layout.dart';

void main() {
  testWidgets('AppButton renders label and triggers callback', (tester) async {
    bool pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppButton(label: 'Submit', onPressed: () => pressed = true),
        ),
      ),
    );

    expect(find.text('Submit'), findsOneWidget);
    await tester.tap(find.byType(AppButton));
    expect(pressed, isTrue);
  });

  testWidgets('AppCard renders child content', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AppCard(child: Text('Card Content'))),
      ),
    );

    expect(find.text('Card Content'), findsOneWidget);
  });

  testWidgets('DomainChip renders label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: DomainChip(label: 'Text Domain')),
      ),
    );

    expect(find.text('Text Domain'), findsOneWidget);
  });

  testWidgets('ResponsiveLayout selects mobile layout on phone viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ResponsiveLayout(
            mobile: Text('Mobile View'),
            tablet: Text('Tablet View'),
          ),
        ),
      ),
    );

    expect(find.text('Mobile View'), findsOneWidget);
    expect(find.text('Tablet View'), findsNothing);
  });

  testWidgets('ResponsiveLayout selects tablet layout on tablet viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ResponsiveLayout(
            mobile: Text('Mobile View'),
            tablet: Text('Tablet View'),
          ),
        ),
      ),
    );

    expect(find.text('Tablet View'), findsOneWidget);
    expect(find.text('Mobile View'), findsNothing);
  });
}
