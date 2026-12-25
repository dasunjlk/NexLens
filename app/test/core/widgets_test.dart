import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide LoadingIndicator;
import 'package:nexlens/core/widgets/app_button.dart';
import 'package:nexlens/core/widgets/app_card.dart';
import 'package:nexlens/core/widgets/app_text_field.dart';
import 'package:nexlens/core/widgets/domain_chip.dart';
import 'package:nexlens/core/widgets/loading_indicator.dart';
import 'package:nexlens/core/widgets/responsive_layout.dart';

void main() {
  testWidgets('AppButton primary with icon renders and triggers callback', (
    tester,
  ) async {
    bool pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppButton(
            label: 'Submit',
            icon: Icons.send,
            onPressed: () => pressed = true,
          ),
        ),
      ),
    );

    expect(find.text('Submit'), findsOneWidget);
    expect(find.byIcon(Icons.send), findsOneWidget);
    await tester.tap(find.byType(AppButton));
    expect(pressed, isTrue);
  });

  testWidgets('AppButton primary and secondary without icon render and tap', (
    tester,
  ) async {
    int primaryTaps = 0;
    int secondaryTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AppButton(label: 'Primary', onPressed: () => primaryTaps++),
              AppButton(
                label: 'Secondary',
                isSecondary: true,
                onPressed: () => secondaryTaps++,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Primary'));
    await tester.tap(find.widgetWithText(OutlinedButton, 'Secondary'));
    expect(primaryTaps, 1);
    expect(secondaryTaps, 1);
  });

  testWidgets('AppButton secondary with icon renders and triggers callback', (
    tester,
  ) async {
    var pressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppButton(
            label: 'Cancel',
            isSecondary: true,
            icon: Icons.cancel,
            onPressed: () => pressed = true,
          ),
        ),
      ),
    );

    expect(find.byType(OutlinedButton), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
    await tester.tap(find.byType(OutlinedButton));
    expect(pressed, isTrue);
  });

  testWidgets('AppButton secondary disabled when onPressed is null', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppButton(
            label: 'Cancel',
            isSecondary: true,
            icon: Icons.cancel,
            onPressed: null,
          ),
        ),
      ),
    );

    expect(find.text('Cancel'), findsOneWidget);
    expect(find.byIcon(Icons.cancel), findsOneWidget);
    final button = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
    expect(button.onPressed, isNull);
  });

  testWidgets('AppCard renders child with default and null maxContentWidth', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AppCard(child: Text('Default Width Card')),
              AppCard(maxContentWidth: null, child: Text('Unconstrained Card')),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Default Width Card'), findsOneWidget);
    expect(find.text('Unconstrained Card'), findsOneWidget);

    final constrainedBoxes = tester.widgetList<ConstrainedBox>(
      find.descendant(
        of: find.byType(AppCard).first,
        matching: find.byType(ConstrainedBox),
      ),
    );
    expect(
      constrainedBoxes.any((box) => box.constraints.maxWidth == 720.0),
      isTrue,
    );

    final unconstrainedBoxes = tester.widgetList<ConstrainedBox>(
      find.descendant(
        of: find.byType(AppCard).last,
        matching: find.byType(ConstrainedBox),
      ),
    );
    expect(
      unconstrainedBoxes.any((box) => box.constraints.maxWidth == 720.0),
      isFalse,
    );
  });

  testWidgets('DomainChip renders label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: DomainChip(label: 'Text Domain')),
      ),
    );

    expect(find.text('Text Domain'), findsOneWidget);
  });

  testWidgets('AppTextField renders hint, label, icons, and validates', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? latestChange;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: AppTextField(
              hintText: 'Enter text',
              labelText: 'Label',
              obscureText: true,
              controller: controller,
              onChanged: (value) => latestChange = value,
              prefixIcon: const Icon(Icons.email),
              suffixIcon: const Icon(Icons.clear),
              validator: (val) =>
                  val == null || val.isEmpty ? 'Required' : null,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Enter text'), findsOneWidget);
    expect(find.text('Label'), findsOneWidget);
    expect(find.byIcon(Icons.email), findsOneWidget);
    expect(find.byIcon(Icons.clear), findsOneWidget);

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.obscureText, isTrue);

    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Required'), findsOneWidget);

    await tester.enterText(find.byType(AppTextField), 'user@example.com');
    expect(latestChange, 'user@example.com');
    expect(formKey.currentState!.validate(), isTrue);
  });

  testWidgets('LoadingIndicator renders spinner and optional message', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              LoadingIndicator(),
              LoadingIndicator(message: 'Loading details...'),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
    expect(find.text('Loading details...'), findsOneWidget);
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

  testWidgets(
    'ResponsiveLayout caps mobile child when tablet builder is omitted',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ResponsiveLayout(mobile: Text('Mobile View'))),
        ),
      );

      expect(find.text('Mobile View'), findsOneWidget);
      expect(find.byType(ConstrainedBox), findsWidgets);
    },
  );
}
