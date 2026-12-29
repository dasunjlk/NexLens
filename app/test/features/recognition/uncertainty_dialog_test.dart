import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/recognition/presentation/widgets/general_fallback_sheet.dart';
import 'package:nexlens/features/recognition/presentation/widgets/uncertainty_dialog.dart';

void main() {
  testWidgets('UncertaintyDialog renders candidates and handles actions', (
    tester,
  ) async {
    RecognitionDomain? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UncertaintyDialog(
            candidates: [
              RouterCandidate(
                domain: RecognitionDomain.packagedProduct,
                confidence: 0.45,
                rationale: 'barcode_hint',
              ),
              RouterCandidate(domain: RecognitionDomain.text, confidence: 0.40),
            ],
            showGeneralFallback: true,
            onDomainSelected: (domain) => selected = domain,
            onGeneralDescription: () {},
            onCancel: () {},
          ),
        ),
      ),
    );

    expect(find.text('What are we looking at?'), findsOneWidget);
    expect(find.text('Packaged Product'), findsOneWidget);
    expect(find.text('45%'), findsOneWidget);
    expect(find.text('barcode_hint'), findsNothing);
    expect(find.text('Possible barcode detected.'), findsOneWidget);
    expect(find.text('Text'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);

    await tester.tap(find.text('Choose another domain'));
    await tester.pumpAndSettle();

    expect(find.text('Prepared Food (Coming soon)'), findsOneWidget);
    expect(find.text('Flora & Fauna (Coming soon)'), findsOneWidget);
    expect(find.text('Equation'), findsOneWidget);

    await tester.tap(find.text('Equation'));
    expect(selected, RecognitionDomain.equation);
  });

  testWidgets(
    'UncertaintyDialog ignores duplicate taps after first selection',
    (tester) async {
      var selectionCount = 0;
      var cancelled = false;
      RecognitionDomain? selected;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UncertaintyDialog(
              candidates: [
                RouterCandidate(
                  domain: RecognitionDomain.packagedProduct,
                  confidence: 0.45,
                ),
                RouterCandidate(
                  domain: RecognitionDomain.text,
                  confidence: 0.40,
                ),
              ],
              showGeneralFallback: true,
              onDomainSelected: (domain) {
                selectionCount++;
                selected = domain;
              },
              onGeneralDescription: () {},
              onCancel: () => cancelled = true,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Packaged Product'));
      await tester.pump();
      await tester.tap(find.text('Packaged Product'));
      await tester.tap(find.text('Text'));
      await tester.tap(find.text('Cancel'));

      expect(selectionCount, 1);
      expect(selected, RecognitionDomain.packagedProduct);
      expect(cancelled, isFalse);
    },
  );

  testWidgets('UncertaintyDialog invokes general description and cancel', (
    tester,
  ) async {
    var generalTapped = false;
    var cancelled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UncertaintyDialog(
            candidates: [
              RouterCandidate(domain: RecognitionDomain.text, confidence: 0.40),
            ],
            showGeneralFallback: true,
            onDomainSelected: (_) {},
            onGeneralDescription: () => generalTapped = true,
            onCancel: () => cancelled = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Use general description'));
    expect(generalTapped, isTrue);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UncertaintyDialog(
            key: const ValueKey('cancel-dialog'),
            candidates: [
              RouterCandidate(domain: RecognitionDomain.text, confidence: 0.40),
            ],
            onDomainSelected: (_) {},
            onCancel: () => cancelled = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Cancel'));
    expect(cancelled, isTrue);
  });

  testWidgets('UncertaintyDialog shows all 5 domains when candidates empty', (
    tester,
  ) async {
    RecognitionDomain? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UncertaintyDialog(
            candidates: const [],
            onDomainSelected: (domain) => selected = domain,
            onCancel: () {},
          ),
        ),
      ),
    );

    expect(find.text('Text'), findsOneWidget);
    expect(find.text('Packaged Product'), findsOneWidget);
    expect(find.text('Prepared Food (Coming soon)'), findsOneWidget);
    expect(find.text('Flora & Fauna (Coming soon)'), findsOneWidget);
    expect(find.text('Equation'), findsOneWidget);

    await tester.tap(find.text('Flora & Fauna (Coming soon)'));
    expect(selected, isNull);

    await tester.tap(find.text('Equation'));
    expect(selected, RecognitionDomain.equation);
  });

  testWidgets('UncertaintyDialog shows ambiguous margin copy', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UncertaintyDialog(
            candidates: [
              RouterCandidate(domain: RecognitionDomain.text, confidence: 0.62),
              RouterCandidate(
                domain: RecognitionDomain.equation,
                confidence: 0.58,
              ),
            ],
            reason: 'ambiguous_margin',
            onDomainSelected: (_) {},
            onCancel: () {},
          ),
        ),
      ),
    );

    expect(
      find.text(
        'Multiple subject types look plausible. Confirm the best match:',
      ),
      findsOneWidget,
    );
  });

  testWidgets('GeneralFallbackSheet renders preview and handles actions', (
    tester,
  ) async {
    var choseDomain = false;
    var dismissed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GeneralFallbackSheet(
            detectedTextPreview: 'Sample label text',
            onChooseDomain: () => choseDomain = true,
            onDismiss: () => dismissed = true,
          ),
        ),
      ),
    );

    expect(find.text('General description fallback'), findsOneWidget);
    expect(find.text('Detected text'), findsOneWidget);
    expect(find.text('Sample label text'), findsOneWidget);

    await tester.tap(find.text('Choose a domain manually'));
    expect(choseDomain, isTrue);

    await tester.tap(find.text('Retake photo'));
    expect(dismissed, isTrue);
  });

  testWidgets('GeneralFallbackSheet renders loading, description, and error', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GeneralFallbackSheet(
            isLoading: true,
            onChooseDomain: () {},
            onDismiss: () {},
          ),
        ),
      ),
    );
    expect(find.text('Generating general description...'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GeneralFallbackSheet(
            descriptionText: 'A printed flyer on a wooden desk.',
            onChooseDomain: () {},
            onDismiss: () {},
          ),
        ),
      ),
    );
    expect(find.text('General description'), findsOneWidget);
    expect(find.text('A printed flyer on a wooden desk.'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GeneralFallbackSheet(
            errorMessage: 'Offline — unable to generate a description.',
            onChooseDomain: () {},
            onDismiss: () {},
          ),
        ),
      ),
    );
    expect(
      find.text('Offline — unable to generate a description.'),
      findsOneWidget,
    );
  });
}
