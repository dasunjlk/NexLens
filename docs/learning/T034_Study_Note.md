---
title: T034 Uncertainty UI (Domain Chooser) — Study Note
task_id: T034
sprint: SP02
branch: 47-t034-uncertainty-ui-domain-chooser
owner: Isira
status: review
version: 1.0
last_updated: 2026-12-17
related_docs: [../task.md, ../product.md, ../design.md, ../decisions.md, ../changelog.md, ../screens/responsive-ui.md, ../specifications/interface-contracts.md]
requirements: [SRS FR-26, SRS FR-27, SRS FR-28, SRS FR-31, SRS FR-32, SRS FR-33, SRS FR-34, SRS IR-40]
interfaces: [I1]
---

# T034 Uncertainty UI (Domain Chooser)

## 1. Purpose

- Completes the user-facing uncertainty and domain-disambiguation UI when the router's confidence falls below threshold, top-candidate margin is narrow (`RoutingAction.askUser`), or no domain candidates are returned (`RoutingAction.generalDescriptionOnly`). [Doc] (`docs/task.md`, T034; `docs/design.md` §5.3)
- Prevents silent wrong-domain guesses while giving the user a fast path to confirm a ranked candidate, pick any of the five domains manually, or fall back to a general description / retake. [Doc] (`docs/product.md` §3; `docs/decisions.md` ADR-05)

## 2. Scope

### In scope

- Enhanced `UncertaintyDialog` (`app/lib/features/recognition/presentation/widgets/uncertainty_dialog.dart`):
  - Ranked `promptCandidates` rendered with domain-specific icons, `AppColors` accents, calibrated confidence badges, and rationale/description subtitles. [Implementation]
  - Reason-aware subtitle copy (`below_threshold` vs. `ambiguous_margin` vs. empty candidates). [Implementation]
  - Collapsible `"Choose another domain"` section (`ActionChip` grid) exposing all remaining `RecognitionDomain` values, or showing all 5 domains directly when `candidates` is empty. [Implementation]
  - Responsive scrollable bottom-sheet layout constrained by `AppBreakpoints.contentMaxWidth` and `SafeArea`. [Implementation]
- `GeneralFallbackSheet` (`app/lib/features/recognition/presentation/widgets/general_fallback_sheet.dart`):
  - Replaces the placeholder `SnackBar` and `AlertDialog` on `generalDescriptionOnly` / `"Use general description"` with a structured sheet showing any `detectedTextPreview` and offering `"Choose a domain manually"` or `"Retake photo"`. [Implementation]
- Local routing decision logging in `RecognitionState` and `RecognitionNotifier` (`routingLogs`, `lastRoutingLog`, `detectedTextPreview`), recording `RoutingDecisionLog` entries including `overridden: true` on manual domain overrides. [Implementation]
- Widget and unit tests in `uncertainty_dialog_test.dart`, `capture_recognition_flow_test.dart`, and `recognition_provider_test.dart`. [Test]

### Explicitly out of scope

- Persisting `RoutingDecisionLog` records to the encrypted SQLite database (`T035`). [Doc] (`docs/task.md`, T035)
- Multimodal VLM general-description text generation when no domain matches (requires a dedicated backend/proxy multimodal general-description endpoint). [Implementation]

## 3. Concepts and How It Works

```text
RecognitionNotifier.recognizeImage()
  └─> POST /v1/recognize -> records RoutingDecisionLog in state.routingLogs
        ├─> RoutingAction.askUser
        │     └─> CaptureScreen -> UncertaintyDialog
        │           ├─> Tap candidate / other domain -> recognizeImage(..., overrideDomain: domain)
        │           ├─> Tap "Use general description" -> GeneralFallbackSheet
        │           └─> Tap "Cancel" -> dismiss
        └─> RoutingAction.generalDescriptionOnly
              └─> CaptureScreen -> GeneralFallbackSheet
                    ├─> Tap "Choose a domain manually" -> UncertaintyDialog (all 5 domains)
                    └─> Tap "Retake photo" -> dismiss
```

## 4. Verification and Evidence

### Commands run

- `dart format lib/features/recognition lib/features/capture test/features/recognition`
- `flutter analyze --no-fatal-infos`
- `flutter test`

## 5. Sources

1. NexLens, `docs/task.md` (`T024`, `T032`, `T034`, `T035`). [Doc]
2. NexLens, `docs/design.md` (§5.3 Uncertainty path). [Doc]
3. NexLens, `docs/decisions.md` (ADR-05). [Doc]
4. NexLens, `docs/screens/responsive-ui.md`. [Doc]
