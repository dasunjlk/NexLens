---
title: T033 Live Text, Equation and Product Result Screens — Study Note
task_id: T033
sprint: SP02
branch: 46-t033-live-text-equation-and-product-result-screens
owner: Isira
status: review
version: 1.0
last_updated: 2026-12-16
related_docs: [../task.md, ../product.md, ../design.md, ../changelog.md, ../specifications/interface-contracts.md]
requirements: [SRS §2.2.2.1, SRS §2.2.2.2, SRS §2.2.2.5]
interfaces: [I6, I7]
---

# T033 Live Text, Equation and Product Result Screens

## 1. Purpose

- Connects `TextResultCard`, `EquationResultCard`, and `ProductResultCard` (`T020` / `T020.1`) to live `UnifiedResult` payloads produced by the text (`T029`), equation (`T030`), and product/publication (`T026`) pipelines via the recognition flow (`T032`). [Doc] (`docs/task.md`, T033)
- Preserves existing sample/mock fallbacks when `ResultScreen` is rendered without a `UnifiedResult` (for previews and `preparedFood` / `floraFauna` domains scheduled in `T048`). [Implementation]

## 2. Scope

### In scope

- Payload adapter constructors in `app/lib/features/result/domain/mock_result_data.dart`:
  - `MockProductData.fromResult(UnifiedResult)` supporting both `product` (`name`, `brand`, `barcode`, `image_url`, `nutrition`) and `publication` (`title`, `authors`, `isbn`, `publish_date`, `cover_url`) payloads. [Implementation]
  - `MockTextData.fromResult(UnifiedResult)` mapping `transcription`, `detected_languages`, and optional `translation`, `summary`, and `explanation` fields. [Implementation]
  - `MockEquationData.fromResult(UnifiedResult)` mapping `parsed_expression` / `raw_expression`, `steps` (`title`, `detail`, `math`), and `answer`. [Implementation]
- Widget updates in `ResultScreen`, `TextResultCard`, `EquationResultCard`, and `ProductResultCard`:
  - `ResultScreen` passes `result` into `TextResultCard`, `EquationResultCard`, and `ProductResultCard`. [Implementation]
  - `ProductResultCard` renders `Image.network` with an `errorBuilder` fallback to the placeholder banner, distinguishes `'Publication'` vs. `'Packaged product'`, hides the food nutrition grid for publications, and omits empty `age`/`barcode` separators. [Implementation]
  - `EquationResultCard` displays step `detail` subtitles when present and wraps `answer` in `Flexible` to prevent horizontal overflow. [Implementation]
  - `TextResultCard` switches between Transcript/Translation/Summary/Explain tabs, copies the active tab's text via `Clipboard.setData`, and uses `Theme.of(context).colorScheme`. [Implementation]
- `RecognizeResponse.toJson()` in `app/lib/features/recognition/data/recognition_api_client.dart`. [Implementation]
- Local `TextPipeline` and `LookupPipeline` dispatch in `app/lib/features/recognition/providers/recognition_provider.dart` when `/v1/recognize` routes to `text` or `packaged_product`. [Implementation]
- Widget tests in `app/test/features/result/result_screen_test.dart` covering live `text`, `equation`, `packagedProduct` (`product` and `publication`) rendering. [Test]

### Explicitly out of scope

- Registering `text` / `packaged_product` pipelines on the backend or wiring local `TextPipeline` / `LookupPipeline` execution into `RecognitionNotifier` (`T031` / `T032` follow-up). [Implementation]
- Changing `EquationPipeline._extract_expression` priority between `text_context` and Gemini Vision (`T030` / `T031` follow-up). [Implementation]
- Live offer enrichment (`WHERE TO BUY`) in `ProductResultCard` (`T040`). [Doc] (`docs/task.md`, T040)
- Live `preparedFood` and `floraFauna` result cards (`T048`). [Doc] (`docs/task.md`, T048)

## 3. Concepts and How It Works

### UnifiedResult to UI adapter flow

```text
UnifiedResult (from RecognitionNotifier / ResultScreen)
  ├─> RecognitionDomain.text            -> TextResultCard     -> MockTextData.fromResult(result)
  ├─> RecognitionDomain.equation        -> EquationResultCard -> MockEquationData.fromResult(result)
  └─> RecognitionDomain.packagedProduct -> ProductResultCard  -> MockProductData.fromResult(result)
```

### Defensive payload adaptation

- Missing or empty string fields fall back to `result.label`, `result.entity`, or explicit UI placeholders (e.g., `'-'` or `'No text detected'`). [Implementation]
- `ProductResultCard` checks `payload['lookup_type'] == 'publication'` via `MockProductData.isPublication` so books from Open Library do not render food nutrition boxes. [Implementation]
- `ProductResultCard` hides the `WHERE TO BUY` section when `prices` is empty. [Implementation]

## 4. Implementation Notes

- **Files added/updated:**
  - `app/lib/features/result/domain/mock_result_data.dart`
  - `app/lib/features/result/presentation/result_screen.dart`
  - `app/lib/features/result/presentation/widgets/text_result_card.dart`
  - `app/lib/features/result/presentation/widgets/equation_result_card.dart`
  - `app/lib/features/result/presentation/widgets/product_result_card.dart`
  - `app/lib/features/recognition/data/recognition_api_client.dart`
  - `app/test/features/result/result_screen_test.dart`
  - `docs/task.md`
  - `docs/changelog.md`
  - `docs/learning/T033_Study_Note.md`

## 5. Verification and Evidence

### Commands run

- `dart format .` (in `app/`)
- `flutter analyze --no-fatal-infos` (in `app/`)
- `flutter test` (in `app/`)

### Results

- `flutter analyze --no-fatal-infos`: `No issues found! (ran in 4.2s)`. [Test]
- `flutter test`: `178` tests passed (`All tests passed!`), including live `text`, `equation`, `product`, and `publication` widget tests in `app/test/features/result/result_screen_test.dart`. [Test]

### Known gaps / follow-ups

- End-to-end device testing of `text` and `packaged_product` requires wiring `TextPipeline` and `LookupPipeline` into `RecognitionNotifier` (or registering pipelines on the backend `pipeline_registry`). [Implementation]
- `EquationPipeline._extract_expression` currently prefers `context.text_context` (from ML Kit OCR) over Gemini Vision when `text_context` is non-empty, which can misread mathematical symbols on noisy captures. [Implementation]

## 6. Sources

1. NexLens, `docs/task.md` (`T032`, `T033`, `T040`, `T048`). [Doc]
2. NexLens, `docs/product.md` (§3 Recognition domains). [Doc]
3. NexLens, `docs/design.md` (§1 Architectural style, §4 End-to-end data flow). [Doc]
4. NexLens, `docs/changelog.md` (`SP02 (T033, #46)`). [Doc]
