---
title: T030 Equation Pipeline (Parse, Solve, Explain Steps) — Study Note
task_id: T030
sprint: SP02
branch: Task/T030-equation-pipeline
owner: Varminsiva
status: review
version: 1.0
last_updated: 2026-12-11
related_docs: [../design.md, ../ml.md, ../api.md, ../testing.md, ../specifications/interface-contracts.md]
requirements: [SRS FR-65, SRS FR-66, SRS FR-67, SRS FR-68, SRS FR-69, SRS FR-70]
interfaces: [I1, I2]
---

# T030 Equation Pipeline (Parse, Solve, Explain Steps)

## 1. Purpose
- Implements `EquationPipeline` (`BasePipeline` from T014) for `RecognitionDomain.EQUATION` to extract printed mathematical expressions, normalize and parse them into SymPy, solve or simplify symbolically, and return step-by-step explanations with a confirmation prompt in `UnifiedResult`. [Doc] (docs/ml.md §5; docs/design.md §2–§4)
- Linked requirements: **SRS FR-65–70**, **UCS-08**. [Doc] (docs/testing.md §3)

## 2. Scope
- In scope:
  - `EquationPipeline` in `backend/app/services/equation_pipeline.py`. [Doc]
  - `sympy>=1.13,<2.0` dependency in `backend/requirements.txt`. [Doc]
  - Unit tests in `backend/tests/test_equation_pipeline.py`. [Doc]
- Explicitly out of scope:
  - `/recognize` endpoint wiring (T031) and live equation result UI (T033). [Doc] (docs/task.md)

## 3. Concepts and How It Works
- **Expression extraction**: Checks `context.text_context`, `context.metadata["expression"]`, optional async `parser_fn`, and `GeminiClient` (`EQUATION_EXTRACTION_SCHEMA`, forwarding `image_base64` and `image_mime_type` from `context.metadata` when present). [Doc] (backend/app/services/equation_pipeline.py)
- **Symbolic solve & explanation**: Normalizes Unicode math operators (`−`, `×`, `÷`, `^`), parses with SymPy `parse_expr` (implicit multiplication + `^` conversion), solves `sp.Eq` via `sp.solve` or simplifies expressions via `sp.simplify` / `sp.N`, and emits structured `steps` plus `confirmation_prompt`. [Doc]
- **Fail-soft handling**: Missing expressions or `GeminiClientError` / parse errors in Gemini extraction return `unresolved=True` with warnings; malformed expressions after extraction return `answer=None` with low confidence (`<= 0.35`) and a fallback step. [Doc]

## 4. Verification and Evidence
- `ruff check` & `ruff format --check` on `backend/app/services/equation_pipeline.py` and `backend/tests/test_equation_pipeline.py`. [Test]
- CI `Backend (black, ruff, mypy, pytest)` on PR #148. [Test]
