import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/consent_repository.dart';
import '../models/consent_record.dart';

final consentStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

final consentRepositoryProvider = Provider<ConsentRepository>(
  (ref) => ConsentRepository(storage: ref.watch(consentStorageProvider)),
);

class TrainingConsentNotifier extends AsyncNotifier<ConsentRecord?> {
  @override
  Future<ConsentRecord?> build() async {
    final repo = ref.watch(consentRepositoryProvider);
    return repo.getActiveTrainingConsent();
  }

  Future<void> grant({
    required String id,
    required String userId,
    required String policyVersion,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(consentRepositoryProvider);
      return repo.grantConsent(
        id: id,
        userId: userId,
        scope: ConsentScope.trainingContribution,
        policyVersion: policyVersion,
      );
    });
  }

  Future<void> revoke() async {
    final current = state.asData?.value;
    if (current == null || !current.isActive) return;

    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(consentRepositoryProvider);
      await repo.revokeConsent(current);
      return null;
    });
  }
}

final trainingConsentProvider =
    AsyncNotifierProvider<TrainingConsentNotifier, ConsentRecord?>(
      TrainingConsentNotifier.new,
    );
