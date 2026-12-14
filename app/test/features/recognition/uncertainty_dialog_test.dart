import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/recognition/presentation/widgets/uncertainty_dialog.dart';

void main() {
  testWidgets('UncertaintyDialog renders candidates and handles actions', (
    tester,
  ) async {
    RecognitionDomain? selected;
    var generalTapped = false;
    var cancelled = false;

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
            onGeneralDescription: () => generalTapped = true,
            onCancel: () => cancelled = true,
          ),
        ),
      ),
    );

    expect(find.text('What are we looking at?'), findsOneWidget);
    expect(find.text('PACKAGED PRODUCT'), findsOneWidget);
    expect(find.text('45%'), findsOneWidget);
    expect(find.text('barcode_hint'), findsOneWidget);
    expect(find.text('TEXT'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);

    await tester.tap(find.text('PACKAGED PRODUCT'));
    expect(selected, RecognitionDomain.packagedProduct);

    await tester.tap(find.text('Use general description'));
    expect(generalTapped, isTrue);

    await tester.tap(find.text('Cancel'));
    expect(cancelled, isTrue);
  });
}
