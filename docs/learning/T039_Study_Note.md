---
title: T039 Local Vector Store and History Embeddings — Study Note
task_id: T039
sprint: SP03
branch: 52-t039-local-vector-store-and-history-embeddings
owner: Isira
status: review
version: 1.0
last_updated: 2026-12-29
related_docs: [../task.md, ../design.md, ../ml.md, ../security.md, ../changelog.md]
requirements: [SRS FR-98, SRS FR-100, SRS DR-01, SRS DR-04, SRS DR-05, SRS NFR-07, SRS NFR-14, SRS NFR-18]
interfaces: [none]
---

# T039 Local Vector Store and History Embeddings

## 1. Purpose

- Implements the on-device semantic vector store (`ObjectBox`) and text embedding generation layer for local recognition history (`T013`, `T035`), unblocking semantic history search (`T055`) in SP04. [Doc] (`docs/task.md`; `HLD §3.12, §4.2, §5.4`)
- Keeps all history embeddings strictly on-device, isolated per `profile_id`, and synchronized with history saves and deletions. [Doc] (`HLD §4.2, §7.3, §7.4`; `SRS FR-100`)

## 2. Scope

### In scope

- **Vector store schema & implementation (`app/lib/data/local/`):**
  - `VectorStore` interface, `HistoryVectorEntry`, `VectorSearchMatch`, `VectorSourceType` (`RESULT_TEXT | IMAGE_EMBEDDING`), L2 normalization / cosine similarity helpers, and `InMemoryVectorStore` (`vector_store.dart`).
  - `ObjectBoxVectorStore` and `HistoryVectorRecord` with a 384-dimensional HNSW cosine index (`objectbox_vector_store.dart`, `objectbox.g.dart`, `objectbox-model.json`).
  - `vectorStoreProvider` and `textEmbeddingServiceProvider` (`vector_store_provider.dart`).
- **Text embedding service (`app/lib/ml/text_embedding_service.dart`):**
  - `TextEmbeddingService`, `EmbeddingConfig`, and `buildIndexableTextFromResult(UnifiedResult)`.
  - `LiteRtTextEmbeddingService` (WordPiece tokenizer + `tflite_flutter` runner) and `HashingFallbackTextEmbeddingService` (`fallback-hash-v1`) when no `.tflite` asset is bundled yet.
- **History & account lifecycle sync:**
  - `HistorySemanticIndex` (`history_semantic_index.dart`) with `indexResult`, `removeCapture`, `removeAllForUser`, `rebuildStaleEntries` (`SRS DR-05`), and `search`.
  - Best-effort indexing on `HistoryRepository.saveRecognition` and vector purging on `HistoryRepository.deleteHistoryItem` and `localUserDataCleanerProvider` (`auth_provider.dart`).

### Explicitly out of scope

- Semantic search query UX (`T055`) and search UI (`T061`). [Doc] (`docs/task.md`)
- Image embeddings (`IMAGE_EMBEDDING` population awaits the on-device vision backbone in `T038`/`T049`). [Doc] (`docs/task.md`)

## 3. Verification and Evidence

- `dart format --set-exit-if-changed .` — 157 files formatted, 0 changes. [Test]
- `flutter analyze --no-fatal-infos` — exited with code 0 (0 issues in T039 files). [Test]
- `flutter test --coverage` — all 325 tests passed; filtered line coverage 82.25% (4694 / 5707), above the 80% CI gate. [Test]

## 4. Open Notes

- Bundled `app/assets/models/minilm_l6_v2_int8.tflite` (23.7 MB, `NeuML/all-MiniLM-L6-v2-litert`, Apache-2.0) and `app/assets/models/minilm_vocab.txt` (`sentence-transformers/all-MiniLM-L6-v2`, Apache-2.0), within the `≤ 25 MB` model budget (`AI/ML §5`).
- ObjectBox stores vectors in app-private storage (not SQLCipher-encrypted); confirm acceptability under `SRS NFR-18` during the `T071` security review.
