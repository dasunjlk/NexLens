---
title: T032 Recognition Flow in the App — Study Note
task_id: T032
sprint: SP02
branch: 45-t032-recognition-flow-in-the-app
owner: Isira
status: review
version: 1.0
last_updated: 2026-12-14
related_docs: [../task.md, ../product.md, ../design.md, ../api.md, ../decisions.md, ../testing.md, ../specifications/interface-contracts.md]
requirements: [SRS FR-25, SRS FR-27, SRS FR-28, SRS FR-29, SRS FR-30, SRS FR-31, SRS IR-39, SRS IR-40]
interfaces: [I1, I2, I3, I7]
---

# T032 Recognition Flow in the App

## 1. Purpose

- Connects live camera capture (`T019` / `T019.1`), on-device barcode and OCR perception (`T011` / `T017`), the backend `/v1/recognize` proxy endpoint (`T031`), uncertainty fallback (`T024`), and `ResultScreen` navigation (`T020`) in the Flutter app. [Doc] (`docs/task.md`, T032)
- Enables a single shutter tap on `CaptureScreen` to produce a routed `UnifiedResult` or prompt the user to disambiguate low-confidence domains. [Implementation]

## 2. Scope

### In scope

- Typed HTTP client (`RecognitionApiClient`, `RecognizeRequest`, `RecognizeResponse`, `RecognitionApiException`) targeting `POST /v1/recognize` with Supabase bearer token authentication and explicit error handling. [Implementation]
- Riverpod state (`RecognitionState`) and controller (`RecognitionNotifier`) that:
  - reads captured JPEG bytes and runs `BarcodeDecoderService` + `OnDeviceOCRService`,
  - sends `deterministic_prefilter` first and falls back to `vision_classifier` when `general_description_only` is returned,
  - handles `overrideDomain` re-dispatch from user selection, and
  - surfaces API/pipeline failures and unresolved results cleanly. [Implementation]
- `CaptureScreen` integration: shutter trigger, loading overlay during recognition, error `SnackBar`, `UncertaintyDialog` bottom sheet on `ask_user`, fallback `AlertDialog` on `general_description_only`, and navigation to `ResultScreen(result: ...)`. [Implementation]
- `ResultScreen` domain routing from `UnifiedResult.domain` to the corresponding domain card widget. [Implementation]
- Unit and widget tests for `RecognitionApiClient`, `RecognitionNotifier`, `UncertaintyDialog`, and `CaptureScreen` recognition flow. [Test]

### Explicitly out of scope

- Live data binding inside `TextResultCard`, `EquationResultCard`, and `ProductResultCard` (`T033`). [Doc] (`docs/task.md`, T033)
- Final uncertainty chooser UI polish (`T034`). [Doc] (`docs/task.md`, T034)
- Persisting recognition results to the encrypted local database (`T035`). [Doc] (`docs/task.md`, T035)
- Registering `TextPipeline` or `LookupPipeline` in `backend/app/main.py` or on-device pipeline dispatch for `text`/`packaged_product`. [Implementation]

## 3. Concepts and How It Works

### End-to-end app recognition flow

```text
CaptureScreen shutter tap
  └─> CaptureNotifier.takePicture() -> imagePath
        └─> RecognitionNotifier.recognizeImage(imagePath)
              ├─> BarcodeDecoderService.decode()
              ├─> OnDeviceOCRService.recognizeText()
              └─> POST /v1/recognize (strategy: deterministic_prefilter)
                    ├─> general_description_only -> retry with vision_classifier
                    ├─> ask_user                 -> UncertaintyDialog -> overrideDomain retry
                    ├─> general_description_only -> fallback AlertDialog
                    └─> auto_dispatch            -> ResultScreen(result: activeResult)
```

### Auth & contract validation

- `RecognitionApiClient` resolves `BACKEND_BASE_URL` via `--dart-define` in `recognitionApiClientProvider` and attaches the Supabase access token from `authProvider`. [Implementation]
- Requests fail fast client-side with `401` (`RecognitionApiException`) if `accessTokenProvider` (or `authToken`) resolves to `null` or empty. [Implementation]
- `RecognizeResponse.fromJson` validates `action` against `RoutingAction.values` and throws `FormatException` on unknown values. [Implementation]

## 4. Implementation Notes

- **Files added/updated:**
  - `app/lib/features/recognition/data/recognition_api_client.dart`
  - `app/lib/features/recognition/domain/recognition_state.dart`
  - `app/lib/features/recognition/providers/recognition_provider.dart`
  - `app/lib/features/recognition/presentation/widgets/uncertainty_dialog.dart`
  - `app/lib/features/capture/presentation/capture_screen.dart`
  - `app/lib/features/result/presentation/result_screen.dart`
  - `app/test/features/recognition/recognition_api_client_test.dart`
  - `app/test/features/recognition/recognition_provider_test.dart`
  - `app/test/features/recognition/uncertainty_dialog_test.dart`
  - `app/test/features/recognition/capture_recognition_flow_test.dart`

## 5. Verification and Evidence

### Commands run

- `dart format lib/features/recognition lib/features/capture test/features/recognition`
- `flutter analyze --no-fatal-infos`
- `flutter test test/features/recognition test/features/capture test/features/result test/features/router`

### Results

- `dart format`: clean. [Test]
- `flutter analyze --no-fatal-infos`: `No issues found!`. [Test]
- `flutter test`: `+74: All tests passed!` across recognition, capture, result, and router suites. [Test]

### Unverified

- Live end-to-end `/v1/recognize` execution on a real device with team Supabase (`SUPABASE_URL`, `SUPABASE_ANON_KEY`) and Gemini (`GEMINI_API_KEY`) credentials.
- End-to-end `text` and `packaged_product` execution (currently only `EquationPipeline` is registered in `backend/app/main.py`; `TextPipeline` and `LookupPipeline` live on-device in Dart).
- Live payload rendering inside domain result cards (scoped to `T033`).

## 6. Sources

1. NexLens, `docs/task.md` (`T032`, `T033`, `T034`, `T035`). [Doc]
2. NexLens, `docs/specifications/interface-contracts.md` (`RouterOutput` v1, `SRS IR-39`, `IR-40`). [Doc]
3. Backend `/v1/recognize` contract (`backend/app/routers/recognize.py`, `backend/app/schemas/proxy.py`). [Implementation]
