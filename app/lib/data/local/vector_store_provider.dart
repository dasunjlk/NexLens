import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ml/text_embedding_service.dart';
import 'objectbox_vector_store.dart';
import 'vector_store.dart';

final vectorStoreProvider = FutureProvider<VectorStore>((ref) async {
  VectorStore store;
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    store = InMemoryVectorStore();
  } else {
    try {
      store = await ObjectBoxVectorStore.create().timeout(
        const Duration(seconds: 2),
      );
    } catch (e) {
      debugPrint(
        'ObjectBoxVectorStore unavailable ($e); falling back to InMemoryVectorStore.',
      );
      store = InMemoryVectorStore();
    }
  }
  ref.onDispose(() {
    store.close();
  });
  return store;
});

final textEmbeddingServiceProvider = FutureProvider<TextEmbeddingService>((
  ref,
) async {
  TextEmbeddingService service;
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    service = const HashingFallbackTextEmbeddingService();
  } else {
    try {
      service = await LiteRtTextEmbeddingService.create().timeout(
        const Duration(seconds: 2),
      );
    } catch (e) {
      debugPrint(
        'LiteRT embedding model unavailable ($e); using HashingFallbackTextEmbeddingService.',
      );
      service = const HashingFallbackTextEmbeddingService();
    }
  }
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});
