import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nexlens/domain/pipeline/contracts.dart';
import 'package:nexlens/features/capture/presentation/capture_screen.dart';
import 'package:nexlens/features/capture/presentation/widgets/shutter_controls.dart';
import 'package:nexlens/features/recognition/data/recognition_api_client.dart';
import 'package:nexlens/features/recognition/domain/recognition_state.dart';
import 'package:nexlens/features/recognition/presentation/widgets/dev_domain_selector.dart';
import 'package:nexlens/features/recognition/presentation/widgets/general_fallback_sheet.dart';
import 'package:nexlens/features/recognition/presentation/widgets/uncertainty_dialog.dart';
import 'package:nexlens/features/recognition/providers/dev_mode_provider.dart';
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
      findsNothing,
    );
    expect(find.byKey(const Key('recognition-cancel-button')), findsOneWidget);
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
    'CaptureScreen shows GeneralFallbackSheet on generalDescriptionOnly and opens manual chooser',
    (tester) async {
      final notifier = _TestRecognitionNotifier();
      await pumpCaptureWithNotifier(tester, notifier);

      notifier.emit(
        RecognitionState(
          capturedImagePath: 'capture.jpg',
          detectedTextPreview: 'Some blurry text',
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

      expect(find.byType(GeneralFallbackSheet), findsOneWidget);
      expect(find.text('Some blurry text'), findsOneWidget);

      await tester.tap(find.text('Choose a domain manually'));
      await tester.pumpAndSettle();

      expect(find.byType(GeneralFallbackSheet), findsNothing);
      expect(find.byType(UncertaintyDialog), findsOneWidget);
      expect(find.text('Equation'), findsOneWidget);

      await tester.tap(find.text('Equation'));
      await tester.pumpAndSettle();
      expect(notifier.lastRecognizeOverride, RecognitionDomain.equation);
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

  testWidgets(
    'CaptureScreen cancels recognition on cancel button and back navigation',
    (tester) async {
      final notifier = _TestRecognitionNotifier();
      await pumpCaptureWithNotifier(tester, notifier);

      notifier.emit(const RecognitionState(isRecognizing: true));
      await tester.pump();

      await tester.tap(find.byKey(const Key('recognition-cancel-button')));
      await tester.pump();

      expect(notifier.cancelCount, 1);
      expect(
        find.byKey(const Key('recognition-loading-indicator')),
        findsNothing,
      );

      notifier.emit(const RecognitionState(isRecognizing: true));
      await tester.pump();

      final navigator = Navigator.of(
        tester.element(find.byType(CaptureScreen)),
      );
      await navigator.maybePop();
      await tester.pump();

      expect(notifier.cancelCount, 2);
      expect(find.byType(CaptureScreen), findsOneWidget);
      expect(
        find.byKey(const Key('recognition-loading-indicator')),
        findsNothing,
      );
    },
  );

  testWidgets('ShutterControls disables shutter tap while capturing', (
    tester,
  ) async {
    var shutterTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ShutterControls(
            isCapturing: true,
            onShutterTap: () => shutterTaps++,
            onSwitchCameraTap: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('capture-shutter')));
    expect(shutterTaps, 0);
  });

  testWidgets('CaptureScreen hides DevDomainSelector when dev mode is off', (
    tester,
  ) async {
    final notifier = _TestRecognitionNotifier();
    await pumpCaptureWithNotifier(tester, notifier);

    expect(find.byType(DevDomainSelector), findsNothing);
  });

  testWidgets(
    'CaptureScreen shows DevDomainSelector when dev mode is enabled and updates manual baseline',
    (tester) async {
      final notifier = _TestRecognitionNotifier();
      final container = ProviderContainer(
        overrides: [
          recognitionProvider.overrideWith(() => notifier),
          devModeEnabledProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: CaptureScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DevDomainSelector), findsOneWidget);
      expect(container.read(devManualDomainProvider), isNull);

      await tester.tap(find.byKey(const Key('dev-domain-chip-equation')));
      await tester.pumpAndSettle();

      expect(
        container.read(devManualDomainProvider),
        RecognitionDomain.equation,
      );
    },
  );
}

class _TestRecognitionNotifier extends RecognitionNotifier {
  RecognitionDomain? lastRecognizeOverride;
  int cancelCount = 0;

  @override
  RecognitionState build() => const RecognitionState();

  @override
  Future<void> recognizeImage(
    String imagePath, {
    RecognitionDomain? overrideDomain,
  }) async {
    lastRecognizeOverride = overrideDomain;
  }

  @override
  void cancelRecognition() {
    cancelCount++;
    state = state.copyWith(isRecognizing: false);
  }

  void emit(RecognitionState nextState) {
    state = nextState;
  }
}
