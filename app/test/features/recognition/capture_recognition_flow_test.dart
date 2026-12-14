import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/capture/presentation/capture_screen.dart';
import 'package:nexlens/features/recognition/data/recognition_api_client.dart';
import 'package:nexlens/features/recognition/domain/recognition_state.dart';
import 'package:nexlens/features/recognition/presentation/widgets/uncertainty_dialog.dart';
import 'package:nexlens/features/recognition/providers/recognition_provider.dart';
import 'package:nexlens/features/result/presentation/result_screen.dart';
import 'package:nexlens/features/router/uncertainty_policy.dart';

void main() {
  Future<void> pumpCaptureWithNotifier(
    WidgetTester tester,
    _TestRecognitionNotifier notifier,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [recognitionProvider.overrideWith(() => notifier)],
        child: const MaterialApp(home: CaptureScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('CaptureScreen shows loading indicator while recognizing', (
    tester,
  ) async {
    final notifier = _TestRecognitionNotifier();
    await pumpCaptureWithNotifier(tester, notifier);

    notifier.emit(const RecognitionState(isRecognizing: true));
    await tester.pump();

    expect(
      find.byKey(const Key('recognition-loading-indicator')),
      findsOneWidget,
    );
  });

  testWidgets('CaptureScreen shows SnackBar when recognition fails', (
    tester,
  ) async {
    final notifier = _TestRecognitionNotifier();
    await pumpCaptureWithNotifier(tester, notifier);

    notifier.emit(const RecognitionState(errorMessage: 'Network timeout'));
    await tester.pump();

    expect(find.text('Network timeout'), findsOneWidget);
  });

  testWidgets('CaptureScreen opens UncertaintyDialog on askUser', (
    tester,
  ) async {
    final notifier = _TestRecognitionNotifier();
    await pumpCaptureWithNotifier(tester, notifier);

    notifier.emit(
      RecognitionState(
        capturedImagePath: 'capture.jpg',
        response: RecognizeResponse(
          action: RoutingAction.askUser,
          routerOutput: RouterOutput(
            candidates: [
              RouterCandidate(
                domain: RecognitionDomain.equation,
                confidence: 0.45,
              ),
            ],
            threshold: 0.5,
            unresolved: true,
          ),
          promptCandidates: [
            RouterCandidate(
              domain: RecognitionDomain.equation,
              confidence: 0.45,
            ),
          ],
          generalDescriptionFallback: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(UncertaintyDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(UncertaintyDialog), findsNothing);
  });

  testWidgets(
    'CaptureScreen shows fallback AlertDialog on generalDescriptionOnly',
    (tester) async {
      final notifier = _TestRecognitionNotifier();
      await pumpCaptureWithNotifier(tester, notifier);

      notifier.emit(
        RecognitionState(
          response: RecognizeResponse(
            action: RoutingAction.generalDescriptionOnly,
            routerOutput: RouterOutput(
              candidates: const [],
              threshold: 0.5,
              unresolved: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not identify the subject'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('Could not identify the subject'), findsNothing);
    },
  );

  testWidgets('CaptureScreen navigates to ResultScreen on activeResult', (
    tester,
  ) async {
    final notifier = _TestRecognitionNotifier();
    await pumpCaptureWithNotifier(tester, notifier);

    notifier.emit(
      RecognitionState(
        activeResult: UnifiedResult(
          domain: RecognitionDomain.equation,
          confidence: 0.95,
          dataSource: SourceAttribution(
            sourceName: 'SymPy',
            sourceType: 'solver',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ResultScreen), findsOneWidget);
  });
}

class _TestRecognitionNotifier extends RecognitionNotifier {
  @override
  RecognitionState build() => const RecognitionState();

  void emit(RecognitionState nextState) {
    state = nextState;
  }
}
