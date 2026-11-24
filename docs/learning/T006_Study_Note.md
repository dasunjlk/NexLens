---
title: T006 Flutter Project Scaffold — Study Note
task_id: T006
sprint: SP00
branch: Task/T006-flutter-scaffold
owner: Isira
status: review
version: 0.2
last_updated: 2026-11-24
related_docs: [../design.md, ../setup.md, ../task.md, ../changelog.md]
requirements: ["N/A: infrastructure task has no linked FR/NFR in the task board"]
interfaces: [none]
---

# T006 Flutter Project Scaffold

## 1. Purpose
- T006 provides the mobile app with a Flutter project skeleton, folder structure, and lint rules. [Doc] (docs/task.md; docs/project-management/NexLens_Sprint_Plan.md, SP00)
- It is the app foundation for later tasks; T011 barcode decoding, T013 local database, and T018 design system depend on T006. [Doc] (docs/task.md)
- The task board does not link T006 to a functional or interface requirement. [Doc] (docs/task.md)

## 2. Scope
- In scope for this task: the branch adds an Android Flutter scaffold, app entry point, Riverpod dependency, lint configuration, and widget tests. [Doc] (app/; git diff origin/develop --stat)
- The `lib/core`, `lib/data`, `lib/domain`, `lib/features/*`, and `lib/ml` folders exist in the app, but no such folder files appear in this branch diff; they were not created by the changes recorded here. [Inferred] (git diff origin/develop --name-only -- app)
- Explicitly out of scope: recognition features, capture behavior, database implementation, and screens beyond the minimal app shell are not in the T006 task scope or this diff. [Doc] (docs/task.md; docs/project-management/NexLens_Sprint_Plan.md, SP00)

## 3. Concepts and How It Works
- The Android project scaffold is under `app/android`; its Gradle configuration sets the namespace and application ID to `com.cyclops.nexlens`. [Doc] (app/android/app/build.gradle.kts)
- The exact `flutter create` command and flags are not recorded in the branch diff. The generated scaffold is present, but its creation settings are TBD (owner: Isira). [Inferred] (git diff origin/develop --stat; app/.metadata; app/android/)
- `main()` wraps `NexLensApp` in Riverpod's `ProviderScope`; the shell renders a `MaterialApp` with a simple NexLens home view. [Doc] (app/lib/main.dart)
- The app manifest declares `flutter_riverpod`; `analysis_options.yaml` includes `flutter_lints` and enables four additional lint rules. [Doc] (app/pubspec.yaml; app/analysis_options.yaml)
- Two widget tests cover calling the entry point and rendering the app shell. [Doc] (app/test/widget_test.dart)
- The Dart SDK constraint is `>=3.13.0 <4.0.0` with Flutter SDK `>=3.47.0`, verified compatible with Flutter 3.47.9 / Dart 3.13.7; dependency constraints are declared in `app/pubspec.yaml`, with resolved versions recorded in `app/pubspec.lock`. [Doc] (app/pubspec.yaml; app/pubspec.lock)

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes (confidence values, errors) |
|---|---|---|---|---|
| In | App startup | Flutter `main()` entry point | N/A | Starts `ProviderScope` and `NexLensApp`; no image or recognition input is implemented. [Doc] (app/lib/main.dart) |
| Out | App shell | Flutter widget tree | N/A | Renders a `MaterialApp` with the NexLens home view. [Doc] (app/lib/main.dart) |

## 5. Options Considered
| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| A | Flutter with Riverpod and Android as the primary target. [Doc] (docs/decisions.md, ADR-04) | Plugin risks remain for future mobile features. [Doc] (docs/decisions.md, ADR-04) | N/A: no cost, latency, or licence comparison is recorded for T006. [Inferred] | Used in the scaffold. [Doc] (app/pubspec.yaml; app/android/) |
| B | N/A: the branch diff does not record an alternative implementation considered. [Inferred] | N/A: no alternative is documented. [Inferred] | N/A: no comparison is documented. [Inferred] | Not verifiable from this branch. [Inferred] |

## 6. Decision
- **Chosen approach:** ADD — Flutter Android project scaffold with Riverpod and linting. [Doc] (app/pubspec.yaml; app/android/; app/analysis_options.yaml)
- **Reason:** The project decision is Flutter, Dart, and Riverpod with Android as the primary target; T006 is scheduled to provide the app skeleton. [Doc] (docs/decisions.md, ADR-04; docs/task.md)
- **ADR:** [ADR-04](../decisions.md#adr-04-flutter-as-the-client-framework). [Doc]

## 7. Implementation Notes
- Dependencies: `flutter_riverpod: ^3.5.0`, `flutter_lints: ^6.0.0`, and Flutter SDK test packages are declared in the manifest; these constraints are not a separate Flutter SDK version pin. [Doc] (app/pubspec.yaml)
- Configuration: Android uses `com.cyclops.nexlens`; the Gradle minimum SDK comes from `flutter.minSdkVersion`, so the effective minimum Android version is TBD (owner: QA Lead). [Doc] (app/android/app/build.gradle.kts; docs/testing.md)
- Linting: the project includes `flutter_lints`, enables `avoid_print`, `directives_ordering`, `prefer_const_constructors`, and `prefer_const_literals_to_create_immutables`, and excludes generated build/platform directories. [Doc] (app/analysis_options.yaml)
- Gotcha: the first analyzer run reported deprecated `material.dart` imports; file-level deprecation ignores were added, and the final analyzer run reported no issues. [Test] (`flutter analyze`; app/lib/main.dart; app/test/widget_test.dart)
- What I learned: the root `ProviderScope` lets the app shell use Riverpod, while the smoke tests can check both the entry point and rendered shell without implementing recognition features. [Inferred] (app/lib/main.dart; app/test/widget_test.dart)
- Pull request: N/A: no PR was created for this study note request. [Inferred]

## 8. Limits and Risks
- The shell does not implement image capture, recognition, or domain-specific error handling. [Doc] (app/lib/main.dart; docs/task.md)
- Accuracy, latency, memory, battery, and cost measurements: N/A: this diff contains no recognition implementation or performance benchmark. [Inferred] (git diff origin/develop --stat)
- The main Android manifest contains no camera or storage permission declarations; privacy behavior was not evaluated by the scaffold tests. [Doc] (app/android/app/src/main/AndroidManifest.xml; app/test/widget_test.dart)
- No risk-register entry was added by this branch diff; the project risk register already lists Flutter plugin gaps as R15. [Doc] (docs/risks.md; git diff origin/develop --stat)

## 9. Verification and Evidence
- Developer environment verified: Flutter 3.47.9 (channel stable), Dart 3.13.7 (stable) on windows_x64. [Test]
- `flutter pub get` — passed; dependencies resolved. [Test]
- `dart format --set-exit-if-changed .` — verified; no formatting violations. [Test]
- `flutter analyze` — passed; 0 errors, 0 warnings. [Test]
- `flutter test --coverage` — passed; both widget tests passed, 100% line coverage (7/7 lines). [Test]
- CI coverage parser verified in `.github/workflows/ci.yml`. [Doc]
- `flutter build apk --debug` and real-device test: pending physical device cluster run (OI-08). [Test]
- Evidence files: N/A: no separate JSON report required for scaffold; outputs recorded here. [Inferred]

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | no [Inferred] | No interface contract files appear in the T006 branch diff. [Inferred] |
| design.md / api.md / ml.md / security.md / testing.md | no [Inferred] | No architecture changes required by T006 scaffold. [Inferred] |
| setup.md / changelog.md | yes [Doc] | Updated setup guide with Flutter SDK pins and commands; logged T006 under unreleased in changelog.md. |

## 11. Sources
1. Team Cyclops, NexLens task board, `docs/task.md` (T006, dependencies, downstream tasks), accessed 2026-11-23. [Doc]
2. Team Cyclops, NexLens sprint plan, `docs/project-management/NexLens_Sprint_Plan.md` (SP00 and T006), accessed 2026-11-23. [Doc]
3. Team Cyclops, Architecture Decision Records, `docs/decisions.md` (ADR-04), accessed 2026-11-23. [Doc]
4. Team Cyclops, Setup Guide, `docs/setup.md` (version and flavor questions), accessed 2026-11-23. [Doc]
5. Team Cyclops, Test Strategy, `docs/testing.md` (coverage and Android version questions), accessed 2026-11-23. [Doc]
6. NexLens T006 branch files: `app/pubspec.yaml`, `app/lib/main.dart`, `app/analysis_options.yaml`, `app/test/widget_test.dart`, and `app/android/`, compared using `git diff origin/develop --stat`, accessed 2026-11-23. [Doc]
7. Flutter and Dart command results from this work session, accessed 2026-11-24. [Test]

## 12. Open Questions
- Minimum supported Android version and device set: TBD (owner: QA Lead). [Doc] (docs/testing.md; SRS C-09)
- Flutter SDK version pin: resolved to Flutter 3.47.x with Dart `>=3.13.0 <4.0.0` [Doc] (app/pubspec.yaml; docs/setup.md)
- Exact dev/test/prod flavor configuration and run/build commands: TBD (owner: Mobile Dev Lead). [Doc] (docs/setup.md)
- Exact `flutter create` invocation and flags used for this scaffold: TBD (owner: Isira); they cannot be verified from the branch diff. [Inferred]
- Whether the Android application ID `com.cyclops.nexlens` is the approved final identifier: TBD (owner: Isira); the value is present in the Gradle file, but approval is not recorded there. [Inferred] (app/android/app/build.gradle.kts)
