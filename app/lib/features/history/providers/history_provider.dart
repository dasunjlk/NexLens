import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/local/database_provider.dart';
import '../../../data/local/vector_store_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/history_repository.dart';
import '../data/history_semantic_index.dart';
import '../domain/history_item.dart';

final historySemanticIndexProvider = FutureProvider<HistorySemanticIndex>((
  ref,
) async {
  final vectorStore = await ref.watch(vectorStoreProvider.future);
  final embeddingService = await ref.watch(textEmbeddingServiceProvider.future);
  return HistorySemanticIndex(
    vectorStore: vectorStore,
    embeddingService: embeddingService,
  );
});

final historyRepositoryProvider = FutureProvider<HistoryRepository>((
  ref,
) async {
  final database = await ref.watch(appDatabaseProvider.future);
  return HistoryRepository(
    database: database,
    semanticIndexLoader: () => ref.read(historySemanticIndexProvider.future),
  );
});

final historyUserIdProvider = Provider<String>((ref) {
  final session = ref.watch(authProvider.select((state) => state.session));
  return resolveLocalUserId(session);
});

final historyProvider =
    AsyncNotifierProvider<HistoryNotifier, List<HistoryItem>>(
      HistoryNotifier.new,
    );

class HistoryNotifier extends AsyncNotifier<List<HistoryItem>> {
  @override
  Future<List<HistoryItem>> build() async {
    final userId = ref.watch(historyUserIdProvider);
    final repository = await ref.watch(historyRepositoryProvider.future);
    return repository.getHistoryForUser(userId);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final userId = ref.read(historyUserIdProvider);
      final repository = await ref.read(historyRepositoryProvider.future);
      return repository.getHistoryForUser(userId);
    });
  }

  Future<void> deleteItem(int captureId) async {
    final userId = ref.read(historyUserIdProvider);
    final repository = await ref.read(historyRepositoryProvider.future);
    await repository.deleteHistoryItem(captureId, userId);

    final current = state.value;
    if (current != null) {
      state = AsyncData(
        current
            .where((item) => item.captureId != captureId)
            .toList(growable: false),
      );
    } else {
      await refresh();
    }
  }
}
