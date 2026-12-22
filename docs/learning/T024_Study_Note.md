---
title: T024 Confidence Threshold and Ask-User Fallback Policy — Study Note
task_id: T024
sprint: SP02
branch: 37-t024-confidence-threshold-and-ask-user-fallback-policy
owner: Dasun
status: review
version: 1.0
last_updated: 2026-12-11
related_docs: [../design.md, ../ml.md, ../decisions.md, ../specifications/interface-contracts.md]
requirements: [SRS FR-26, SRS FR-27, SRS FR-28, SRS FR-31, SRS FR-32, SRS FR-33, SRS FR-34, SRS IR-40]
interfaces: [I1]
---

# T024 Confidence Threshold and Ask-User Fallback Policy

## 1. Purpose
- Implements the confidence threshold and ask-user fallback policy (`UncertaintyPolicy`) that gates automatic domain dispatch, prompts the user with ranked candidates + general-description fallback when uncertain, and records `manual_override` decisions for evaluation. [Doc] (docs/decisions.md ADR-05; docs/design.md §5.3)
- Provides the `(SS)` contract for **T034 (Uncertainty UI)** and is consumed by `/recognize` (**T031**) and the app recognition flow (**T032**). [Doc] (docs/task.md)

## 2. Scope
- In scope:
  - Env-backed `uncertainty_*` settings in `backend/app/config/settings.py`. [Doc]
  - Backend `UncertaintyPolicy` (`backend/app/services/uncertainty_policy.py`) and Flutter parity (`app/lib/features/router/uncertainty_policy.dart`). [Doc]
  - Shared fixtures (`backend/tests/fixtures/uncertainty_policy_cases.json`) and unit tests in both Python and Dart. [Doc]
- Explicitly out of scope:
  - Empirical threshold sweeping on Batch 2 (T036) and Uncertainty UI widgets (T034). [Doc] (docs/task.md)

## 3. Concepts and How It Works
- **Three routing actions (`RoutingAction`)**:
  - `auto_dispatch`: Top candidate confidence `>= threshold` and top-1/top-2 margin `>= min_margin`. [Doc]
  - `ask_user`: Candidates exist, but top confidence `< threshold` or margin `< min_margin` → returns up to `max_prompt_candidates` (default `3`) plus `general_description_fallback`. [Doc] (docs/design.md §5.3)
  - `general_description_only`: `candidates` is empty → falls back directly to general description (never a sixth domain). [Doc] (docs/product.md §3)
- **Manual override & logging**: `apply_manual_override(chosen_domain)` produces a resolved `RouterOutput` (`strategy=manual_override`, `confidence=1.0`) and a `RoutingDecisionLog` (`overridden=True`, `latency_ms`, `cost_usd`). [Doc]

## 4. Verification and Evidence
- `dart format` & `flutter analyze --no-pub --no-fatal-infos`: `No issues found!`. [Test]
- `flutter test --no-pub test/features/router/uncertainty_policy_test.dart`: **3/3 tests passed** (matching shared backend JSON fixtures). [Test]
- `ruff check` & `ruff format --check` on `backend/app/config/settings.py`, `backend/app/services/uncertainty_policy.py`, `backend/tests/test_uncertainty_policy.py`: passed. [Test]
- Backend `pytest tests/test_uncertainty_policy.py`: pending CI (`pydantic-settings` not installed in local Python 3.11 environment). [Test]
