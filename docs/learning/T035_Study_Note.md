---
title: T035 History Screen — Study Note
task_id: T035
sprint: SP02
branch: 48-t035-history-screen
owner: Isira
status: review
version: 1.0
last_updated: 2026-12-19
related_docs: [../task.md, ../product.md, ../design.md, ../decisions.md, ../security.md, ../changelog.md, ../screens/responsive-ui.md]
requirements: [SRS FR-80, SRS FR-81, SRS NFR-18, SRS NFR-26, SRS DR-01, SRS DR-02]
interfaces: [none]
---

# T035 History Screen

## 1. Purpose

- Implements on-device recognition history persistence, listing, detail viewing, and deletion backed by the encrypted local SQLite database (`T013`) and live recognition flow (`T032`). [Doc] (`docs/task.md`, T035; `docs/design.md` §5.1)
- Satisfies ADR-02 data locality: captures, structured recognition results, and routing decision logs remain strictly on-device, scoped per user profile. [Doc] (`docs/decisions.md` ADR-02; `docs/security.md` §3, §5)

## 2. Scope

### In scope

- **Database schema & queries (`app/lib/data/local/`):**
  - Added `RoutingDecisionLogs` table (`tables.dart`) and bumped `AppDatabase.schemaVersion` to `2` with `onUpgrade` migration (`app_database.dart`).
  - Added `getHistoryForUser`, `deleteCaptureAndRelated` (transactional cascade delete across `ConversationMessages`, `RecognitionResults`, `RoutingDecisionLogs`, and `Captures`), and `insertRoutingDecisionLog` / `getRoutingDecisionLogsForUser`.
  - Added shared `appDatabaseProvider` (`database_provider.dart`).
- **History domain, repository & provider (`app/lib/features/history/`):**
  - `HistoryItem` model and `HistoryRepository` (`saveRecognition`, `saveRoutingDecisionLog`, `getHistoryForUser`, `deleteHistoryItem`, `resolveLocalUserId`).
  - `HistoryNotifier` (`historyProvider`) for async loading, refresh, and deletion.
- **Recognition persistence (`app/lib/features/recognition/providers/recognition_provider.dart`):**
  - Best-effort persistence of `Capture` + `RecognitionResult` (full `UnifiedResult` JSON round-trip) and `RoutingDecisionLog` on each recognition run.
- **History UI & navigation:**
  - `HistoryScreen` and `HistoryItemCard` with responsive width capping (`AppBreakpoints.contentMaxWidth`), thumbnail/domain-icon preview, domain chip, confidence badge, formatted timestamp, empty/error states, tap-to-open `ResultScreen`, and delete confirmation dialog.
  - Wired `/history` route in `app/lib/main.dart` and `AppNavigation` index `1` (`History`) in `CaptureScreen`.

### Explicitly out of scope

- Semantic vector embeddings and similarity search over history (`T039`, `T055`). [Doc] (`docs/task.md`)
- Resuming grounded chat conversations from history (`T047`). [Doc] (`docs/task.md`)
- JSON/PDF result export (`T060`). [Doc] (`docs/task.md`)

## 3. Verification and Evidence

- `dart format` — clean across modified and added files. [Test]
- `flutter analyze --no-fatal-infos` — `No issues found!`. [Test]
- `flutter test` — verified unit and widget tests for `AppDatabase`, `HistoryRepository`, and `HistoryScreen`. [Test]

## 4. Sources

1. NexLens, `docs/task.md` (`T013`, `T032`, `T034`, `T035`). [Doc]
2. NexLens, `docs/design.md` (§5.1 Persistence boundary). [Doc]
3. NexLens, `docs/security.md` (§2 Data classification, §3 Profile separation, §5 Retention and deletion). [Doc]
4. NexLens, `docs/screens/responsive-ui.md`. [Doc]
