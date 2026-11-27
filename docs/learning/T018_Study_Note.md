---
title: T018 Design System and Flutter Theme — Study Note
task_id: T018
sprint: SP01
branch: Task/T018-design-system
owner: Isira
status: review
version: 0.2
last_updated: 2026-11-26
related_docs: [../design.md, ../setup.md, ../task.md, ../changelog.md]
requirements: ["N/A: shared UI infrastructure task for mobile phone and tablet form factors"]
interfaces: [none]
---

# T018 Design System and Flutter Theme

## 1. Purpose
- T018 establishes the mobile client design system, Material 3 `ThemeData`, domain color tokens, typography scale, spacing/radius tokens, responsive breakpoints, and reusable core widgets under `app/lib/core/` for Android phones and tablets. [Doc] (`docs/task.md`; `docs/product.md` §1)
- It provides the shared UI foundation for downstream SP01 mobile tasks (`T019` capture screen, `T020` result layouts and auth screens, `T021` chat shell). [Doc] (`docs/task.md`)

## 2. Scope
- In scope:
  - Material 3 light and dark `ThemeData` wired into `NexLensApp`. [Doc] (`app/lib/core/theme/app_theme.dart`; `app/lib/main.dart`)
  - Color, typography, spacing, radius, and responsive breakpoint tokens. [Doc] (`app/lib/core/theme/`)
  - Reusable core widgets: `AppButton`, `AppCard`, `AppTextField`, `DomainChip`, `LoadingIndicator`, and `ResponsiveLayout`. [Doc] (`app/lib/core/widgets/`)
  - Unit and widget tests covering the theme, breakpoints, and core widgets. [Doc] (`app/test/`)
- Explicitly out of scope:
  - Camera capture implementation, recognition pipelines, authentication flows, chat logic, local database persistence, and network calls. [Doc] (`docs/task.md`, T019–T021)

## 3. Concepts and How It Works
- **Theme Configuration:** `AppTheme.lightTheme` and `AppTheme.darkTheme` enable `useMaterial3: true`, configure `ColorScheme.fromSeed` with `AppColors.primary`, `AppColors.secondary`, and `AppColors.error`, set `scaffoldBackgroundColor`, and apply `AppTypography.textTheme(...)`. [Doc] (`app/lib/core/theme/app_theme.dart`)
- **Domain & Confidence Tokens:** `AppColors` defines tokens for all five recognition domains (`textDomain`, `productDomain`, `foodDomain`, `floraFaunaDomain`, `equationDomain`) and confidence/error states (`highConfidence`, `mediumConfidence`, `uncertainty`, `error`). [Doc] (`app/lib/core/theme/app_colors.dart`; `docs/product.md` §3)
- **Adaptive Breakpoints:** `AppBreakpoints` defines `compactMax = 599.0` and `mediumMax = 839.0`, with `isPhone(context)` (`<= 599.0`) and `isTablet(context)` (`> 599.0`); `ResponsiveLayout` uses `LayoutBuilder` and `AppBreakpoints.compactMax` to choose between `mobile` and optional `tablet` widgets. [Doc] (`app/lib/core/theme/app_breakpoints.dart`; `app/lib/core/widgets/responsive_layout.dart`)
- **Core Widgets:**
  - `AppButton` renders primary (`ElevatedButton`) or secondary (`OutlinedButton`) actions with optional `icon` and nullable `VoidCallback? onPressed` for disabled states. [Doc] (`app/lib/core/widgets/app_button.dart`)
  - `AppCard` wraps `Card` with `AppRadii.medium` (`12.0`), `AppSpacing.md` (`16.0`) padding, and optional `maxContentWidth` (`720.0` default) to avoid overly wide cards on tablets. [Doc] (`app/lib/core/widgets/app_card.dart`)
  - `AppTextField` wraps `TextFormField` with `hintText`, `labelText`, `obscureText`, `controller`, `onChanged`, `validator`, `prefixIcon`, and `suffixIcon`. [Doc] (`app/lib/core/widgets/app_text_field.dart`)
  - `DomainChip` renders a `Chip` styled with `color.withValues(alpha: 0.15)` and a colored border/label. [Doc] (`app/lib/core/widgets/domain_chip.dart`)
  - `LoadingIndicator` renders a centered `CircularProgressIndicator` with an optional message. [Doc] (`app/lib/core/widgets/loading_indicator.dart`)

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes |
|---|---|---|---|---|
| In | Theme / token parameters | Dart constants and widget props | `AppColors`, `AppSpacing`, `AppRadii`, `AppBreakpoints` | Compile-time design tokens; `maxContentWidth` defaults to `720.0` [Doc] |
| In | Viewport constraints | `MediaQuery` / `BoxConstraints` | Compact `<= 599.0` dp, Tablet `> 599.0` dp | Drives `AppBreakpoints` and `ResponsiveLayout` [Doc] |
| Out | Styled Flutter widgets | `ThemeData` / `Widget` trees | Light and dark Material 3 themes | Rendered via `NexLensApp` and shared widgets [Doc] |

## 5. Options Considered
| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| Flutter Material 3 with centralized `app/lib/core/` tokens and wrappers | Matches ADR-04; consistent styling and tablet width capping across T019–T021 | Requires keeping wrapper props aligned with downstream screen needs | Zero extra package cost; Flutter SDK built-in | ADD [Doc] |
| Direct `material_ui` package dependency in `pubspec.yaml` | Avoids an unused direct dependency | The package is still required transitively by `flutter_riverpod` | Removing it from the lockfile would make the resolved dependency graph incomplete | REPLACE (direct dependency removed; transitive lock entry retained) [Test] |

## 6. Decision
- **Chosen approach:** ADD — Material 3 light/dark `AppTheme`, centralized design tokens, and shared core widgets in `app/lib/core/`. [Doc] (`app/lib/core/`)
- **Reason:** Keeps downstream UI screens (`T019`–`T021`) consistent, avoids duplicated styling logic, and supports phone and tablet viewports without adding unused direct dependencies. [Doc] (`docs/decisions.md`, ADR-04; `docs/product.md` §1)
- **ADR:** [ADR-04](../decisions.md#adr-04-flutter-as-the-client-framework) (no new ADR required). [Doc]

## 7. Implementation Notes
- Dependencies: `flutter` SDK (`>=3.47.0`), `flutter_riverpod: ^3.5.0`, `flutter_lints: ^6.0.0`. `material_ui` is not declared in `app/pubspec.yaml` (it appears in `app/pubspec.lock` only as a transitive dependency of `flutter_riverpod`). [Doc] (`app/pubspec.yaml`; `app/pubspec.lock`)
- Configuration: No secrets or runtime environment keys are used in T018. [Doc]
- Gotchas and fixes:
  - Replaced deprecated `withOpacity` in `DomainChip` with `withValues(alpha: 0.15)` and removed `// ignore_for_file: deprecated_member_use` suppressions. [Doc] (`app/lib/core/widgets/domain_chip.dart`)
  - Made `AppButton.onPressed` nullable (`VoidCallback?`) and switched `icon == null` branches to `ElevatedButton`/`OutlinedButton` directly. [Doc] (`app/lib/core/widgets/app_button.dart`)
  - Replaced hardcoded width check in `ResponsiveLayout` with `AppBreakpoints.compactMax`. [Doc] (`app/lib/core/widgets/responsive_layout.dart`)
  - Extended `AppTextField` with `labelText`, `obscureText`, `validator`, `prefixIcon`, and `suffixIcon` for `T020`/`T021`. [Doc] (`app/lib/core/widgets/app_text_field.dart`)
- Key code paths: `app/lib/main.dart`, `app/lib/core/theme/`, `app/lib/core/widgets/`, `app/test/widget_test.dart`, `app/test/core/`. [Doc]

## 8. Limits and Risks
- Only core tokens and shared widgets are implemented; screen-specific layouts, routing, and API error states remain for `T019`–`T021` and later sprints. [Doc] (`docs/task.md`)
- Flutter 3.50.1 / Dart 3.14.0 emits `deprecated_member_use` `info` notices for `import 'package:flutter/material.dart';` in `flutter analyze`. [Test] (`flutter analyze`)
- Accuracy, inference latency, memory, battery, and cost: N/A — T018 contains no ML or network execution. [Inferred]
- Privacy and security: N/A — T018 handles no user images, credentials, or personal data. [Inferred]

## 9. Verification and Evidence
- `dart format --output=none --set-exit-if-changed .` — passed (0 formatting changes). [Test]
- `flutter analyze --no-fatal-infos` — passed with 13 visible `info` notices (`deprecated_member_use` for `package:flutter/material.dart` on Flutter 3.50.1); the CI command uses this flag so informational migration notices do not fail analysis. [Test]
- `flutter test --coverage` — all widget and theme tests passed across phone (`400x800`) and tablet (`1000x800`) viewports, including `NexLensApp`, `AppTheme`, `AppBreakpoints`, `AppButton` (primary/secondary, with/without icon, disabled), `AppCard` (default and `null` `maxContentWidth`), `DomainChip`, `AppTextField` (`Form` validation and `onChanged`), `LoadingIndicator`, and `ResponsiveLayout`. [Test]
- Real-device verification and `flutter build apk --debug`: pending downstream screen assembly and physical test-device run (OI-08). [Inferred]

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | no | No backend or perception interface changes [Inferred] |
| `docs/task.md`, `docs/changelog.md` | yes | Marked T018 Done (`T019`/`T020` unblocked to `Ready`) and logged T018 under Unreleased in `docs/changelog.md` [Doc] |

## 11. Sources
1. Team Cyclops, `AGENTS.md`, repository rulebook, accessed 2026-11-26. [Doc]
2. Team Cyclops, `docs/task.md` and `docs/project-management/sprints/sprint-01.md` (T018–T021), accessed 2026-11-26. [Doc]
3. Team Cyclops, `docs/decisions.md` (ADR-04), accessed 2026-11-26. [Doc]
4. Flutter & Dart verification output in `app/` (`flutter pub deps`, `flutter analyze`, `flutter test --coverage`, `dart format`), run 2026-11-26. [Test]

## 12. Open Questions
- Whether to adopt `package:material_ui/material_ui.dart` for app UI code to remove the Flutter 3.47+ deprecation notices; `material_ui` remains a transitive dependency of `flutter_riverpod` — owner: Mobile Dev Lead. [Inferred]
