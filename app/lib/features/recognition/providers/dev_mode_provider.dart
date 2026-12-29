import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/pipeline/contracts.dart';

/// Compile-time flag gating developer-only manual domain selection (SRS FR-34).
///
/// Enable via `--dart-define=NEXLENS_DEV_MODE=true`.
const bool kNexLensDevMode = bool.fromEnvironment(
  'NEXLENS_DEV_MODE',
  defaultValue: false,
);

/// Exposes whether developer mode is active (overridable in tests).
final devModeEnabledProvider = Provider<bool>((ref) => kNexLensDevMode);

/// Holds the manual domain baseline selected in developer mode (`null` = auto).
class DevManualDomainNotifier extends Notifier<RecognitionDomain?> {
  @override
  RecognitionDomain? build() => null;

  void selectDomain(RecognitionDomain? domain) {
    state = domain;
  }
}

final devManualDomainProvider =
    NotifierProvider<DevManualDomainNotifier, RecognitionDomain?>(
      DevManualDomainNotifier.new,
    );
