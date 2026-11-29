---
title: T013 Encrypted Local Database Schema — Study Note
task_id: T013
sprint: SP01
branch: Task/T013-local-db
owner: Isira
status: done
version: 0.1
last_updated: 2026-11-28
related_docs: [../design.md, ../security.md, ../task.md, ../changelog.md, ../decisions.md]
requirements: ["Encrypted local storage at rest (NFR-18), local data privacy (ADR-02)"]
interfaces: [none]
---

# T013 Encrypted Local Database Schema

## 1. Purpose
- T013 implements the encrypted local storage layer using SQLite + Drift ORM + SQLCipher (AES-256) with encryption keys stored in the Android KeyStore (`flutter_secure_storage`). [Doc] (docs/design.md §5.1; docs/security.md §2)
- It provides the local persistence foundation for downstream tasks: T027 product cache, T035 history screen, and T039 semantic vector store. [Doc] (docs/task.md)

## 2. Scope
- In scope for this task: defining the 7 core database tables (`UserProfiles`, `Captures`, `RecognitionResults`, `ConversationMessages`, `ApiCaches`, `CostLogs`, `ConsentRecords`), configuring Drift ORM code generator, initializing SQLCipher AES-256 encryption via Android KeyStore, CRUD helper query methods, and unit tests. [Doc] (app/lib/data/local/; app/test/data/local/)
- Explicitly out of scope: vector index storage (handled in T039), UI history screens (T035), or remote Supabase sync beyond Auth/Consent. [Doc] (docs/design.md §5.1; docs/task.md)

## 3. Concepts and How It Works
- **Data Locality (ADR-02):** Captures, recognition results, grounded chat history, and product caches remain strictly on-device in local storage. [Doc] (docs/decisions.md, ADR-02)
- **Encryption at Rest (NFR-18):** SQLite database files on disk are transparently encrypted with SQLCipher (AES-256). [Doc] (docs/security.md §2)
- **Key Storage:** Master database passphrase is generated on first launch and stored securely in the hardware Android KeyStore via `flutter_secure_storage`. [Doc] (app/lib/data/local/app_database.dart)
- **Drift ORM:** Type-safe Dart ORM (`drift: ^2.20.0`) generates `app_database.g.dart` from table classes defined in `tables.dart`. [Doc] (app/lib/data/local/tables.dart)
- **Tables Defined (7 Core Tables):**
  1. `UserProfiles`: Local user profile linked to Supabase Auth ID.
  2. `Captures`: Image capture metadata (local file path, dimensions, quality score, timestamp).
  3. `RecognitionResults`: Output payload for the 5 recognition domains (`domain`, `confidence`, `entity`, `label`, `payloadJson`, `dataSource`, `unresolved`).
  4. `ConversationMessages`: Grounded Q&A messages linked to a capture (`captureId`, `role`, `message`, `confidence`).
  5. `ApiCaches`: Offline product cache (`cacheKey`, `provider`, `responseJson`, `expiresAt`).
  6. `CostLogs`: Latency, model tier, and request cost metrics.
  7. `ConsentRecords`: User consent log for training image contribution.

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | Table companion objects | Drift Companion classes | N/A | Type-safe Dart data input for insertions |
| Out | Encrypted database file | `.sqlite` file on disk | Dynamic | SQLCipher AES-256 encrypted storage |

## 5. Options Considered
| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| A | SQLite + Drift ORM + SQLCipher + KeyStore | Type-safe, encrypted at rest, offline-first, native Android KeyStore integration. [Doc] (docs/design.md §5.1) | Zero cloud cost; ~1ms local query latency. [Doc] | Selected implementation. [Doc] (app/pubspec.yaml) |
| B | Unencrypted SQLite | Simpler setup. | Fails security & privacy requirement NFR-18. [Doc] (docs/security.md §2) | Rejected. [Doc] |

## 6. Decision
- **Chosen approach:** Drift ORM with `sqlite3_flutter_libs` / `SQLCipher` (AES-256) and `flutter_secure_storage` key binding. [Doc] (app/lib/data/local/app_database.dart)
- **Reason:** Satisfies NFR-18 (encryption at rest) and ADR-02 (local data locality). [Doc] (docs/decisions.md, ADR-02)
- **ADR:** [ADR-02](../decisions.md#adr-02-local-history-with-supabase-limited-to-authentication-consent-and-training-data). [Doc]

## 7. Implementation Notes
- Dependencies: `drift: ^2.20.0`, `sqlite3_flutter_libs: ^0.5.24`, `flutter_secure_storage: ^9.2.2`, `path_provider`, and `drift_dev` declared in `app/pubspec.yaml`. [Doc] (app/pubspec.yaml)
- Code Generation: `dart run build_runner build --delete-conflicting-outputs` generates `app_database.g.dart`. [Doc] (app/lib/data/local/app_database.g.dart)
- Unit Testing: In-memory database testing using `NativeDatabase.memory()` in `app/test/data/local/app_database_test.dart`. [Test] (app/test/data/local/app_database_test.dart)

## 8. Limits and Risks
- Database backup exclusion: encrypted database file must be excluded from OS auto-backup to prevent cloud key mismatch on restore. [Doc] (docs/security.md §2)
- Hardware KeyStore availability: if secure storage fails on legacy devices, fallback key generation requires careful error handling. [Doc] (docs/security.md §2)

## 9. Verification and Evidence
- `dart format .` — verified clean formatting across database and test files. [Test]
- `flutter analyze` — passed; 0 errors, 0 warnings. [Test]
- `flutter test test/data/local/app_database_test.dart` — passed all database CRUD and foreign key relationship unit tests. [Test]

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | no [Inferred] | Local storage layer internal to app. [Inferred] |
| design.md / security.md | no [Inferred] | Implements existing HLD §4.1 schema. [Inferred] |
| changelog.md / task.md | yes [Doc] | Updated changelog with T013 entry; marked T013 Done in task board. [Doc] |

## 11. Sources
1. NexLens task board, `docs/task.md` (T013, dependencies, downstream tasks), accessed 2026-11-28. [Doc]
2. NexLens System Design, `docs/design.md` (§5.1 Persistence boundary, HLD §4.1), accessed 2026-11-28. [Doc]
3. Security and Privacy, `docs/security.md` (§2 Data classification, NFR-18), accessed 2026-11-28. [Doc]
4. Architecture Decision Records, `docs/decisions.md` (ADR-02), accessed 2026-11-28. [Doc]

## 12. Open Questions
- Excluded backup configuration in Android Manifest (`android:allowBackup="false"`): to be confirmed by Security Lead. [Doc] (docs/security.md §2)
