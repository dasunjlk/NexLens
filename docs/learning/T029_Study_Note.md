---
title: Text Pipeline — Study Note
task_id: T029
sprint: SP02
branch: Task/T029-text-pipeline
owner: Varminsiva
status: draft
version: 0.1
last_updated: 2026-12-12
related_docs: [product.md, setup.md, security.md, task.md]
requirements: [SRS §2.2.2.1, NFR-22]
interfaces: [none]
---

# Text Pipeline

## 1. Purpose
- Converts on-device OCR output into an ordered, readable transcription and supports optional summaries and simple-language explanations.
- Implements the T014 `CommonPipeline` contract after T017 OCR in the Flutter text lane. AI requests go through the existing authenticated backend proxy (T016), not directly to Gemini.
- Supports the Text domain outputs listed in the product definition [Brief §2; SRS §2.2.2.1].

## 2. Scope
- In scope:
  - Block-level reading order and whitespace cleanup from `OCRResult`.
  - On-request summary and explanation through the existing backend Gemini proxy.
  - Dependency-injected services, Riverpod providers and focused tests.
- Out of scope:
  - Changes to the OCR service or result model (T017).
  - UI/result widgets and direct Gemini API access from Flutter.
  - Line-level spatial ordering: `OCRResult` has block boxes, but no per-line boxes [Inferred].

## 3. Concepts and How It Works
- **Reading order:** Blocks are grouped into rows when their vertical bounding boxes overlap; rows are ordered by top/Y and blocks within a row by left/X [Test].
- **Missing geometry:** If the number of block boxes does not match the number of blocks, original block order is preserved instead of guessing [Test].
- **Line order:** `OCRResult.lines` is kept in its given order; without line boxes the pipeline cannot spatially reorder individual lines [Inferred].
- **Transcription:** Normalizes horizontal whitespace, keeps line breaks within blocks and separates blocks with paragraph breaks. Lines and OCR's full text are fallbacks when blocks are absent [Test].
- **Optional AI:** `processText` only orders/transcribes. `summarize` and `explain` call their injected services only when explicitly invoked [Test].
- **Common pipeline contract:** `recognize(PipelineInput)` uses provided `textContext` or invokes on-device OCR for an image reference, then returns a text-domain `UnifiedResult` [Inferred].
- **Proxy protocol:** Flutter posts a prompt to `/v1/gemini/generate` with the user's bearer token. The backend requires authentication and returns generated text in the `text` field [Doc].
- **Secrets:** Gemini credentials remain on the backend; the Flutter app configures only the backend origin with `BACKEND_BASE_URL` [Doc].

## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes (confidence values, errors) |
|---|---|---|---|---|
| In | OCR result | `OCRResult` | Text, blocks, lines, boxes, languages | `regionBoxes` correspond to blocks; line-level boxes are unavailable [Inferred]. |
| In | Backend origin | `BACKEND_BASE_URL` via `--dart-define` | Absolute HTTP(S) URI | Required when the Gemini proxy provider is used [Inferred]. |
| In | Access token | Current Supabase session token | Non-empty string | Sent as `Authorization: Bearer ...`; absent token raises an authentication error [Test]. |
| Out | Text document | `TextDocument` | Transcription, ordered blocks, languages | No AI request is made while creating it [Test]. |
| Out | Summary / explanation | `SummaryResult` / `ExplanationResult` | Generated text | Requested separately; proxy/network and non-2xx errors are surfaced [Test]. |

## 5. Options Considered
| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| A: Call Gemini directly from Flutter | Fewer hops [Inferred] | Would duplicate the provider integration and put provider credentials on the client, contrary to the backend secret boundary [Doc] | Additional client-side credential risk [Doc] | REJECT |
| B: Call the existing authenticated backend proxy | Reuses the existing backend Gemini service and keeps provider credentials server-side [Doc] | Requires network, configured backend origin and authenticated session [Test] | Network/model use only when user requests a summary or explanation [Inferred] | KEEP |
| C: Run summary and explanation during OCR processing | Could precompute results [Inferred] | Adds unwanted latency and model usage before the user asks [Inferred] | Unnecessary request cost [Inferred] | REJECT |

## 6. Decision
- **Chosen approach:** ADD a block-ordering/transcription pipeline and connect optional AI services to the existing backend proxy.
- **Reason:** Preserves the on-device OCR path, avoids a duplicate/direct Gemini integration, and ensures summary/explanation requests are user-triggered.
- **ADR:** N/A — this implements T029 using the existing proxy architecture; no new architecture decision was recorded.

## 7. Implementation Notes
- Dependencies: Existing Flutter `http` and Riverpod packages; no new package or Gemini SDK was added.
- Configuration: Set `BACKEND_BASE_URL` with `--dart-define=BACKEND_BASE_URL=https://<proxy-host>`. The provider obtains the current access token from auth state.
- Key code paths:
  - `app/lib/features/text/pipeline/services/text_pipeline.dart`
  - `app/lib/features/text/pipeline/utils/reading_order_sorter.dart`
  - `app/lib/features/text/pipeline/services/transcription_service.dart`
  - `app/lib/features/text/pipeline/services/summarization_service.dart`
  - `app/lib/features/text/pipeline/services/explanation_service.dart`
  - `app/lib/features/text/pipeline/providers/text_pipeline_providers.dart`
  - `app/lib/data/remote/gemini_api_client.dart`

## 8. Limits and Risks
- Line ordering is limited to the OCR engine's existing sequence because line bounding boxes are not part of the T017 model [Inferred].
- AI requests require an authenticated session and backend connectivity. Missing credentials, timeouts, malformed responses, and backend error statuses are surfaced as errors [Test].
- When requested, the transcription is sent to the backend for model processing; no image is included in these text-only requests [Test].
- Live proxy deployment behavior and on-device performance were not verified in this task [Test].

## 9. Verification and Evidence
- `flutter analyze --no-fatal-infos` completed with no issues [Test].
- `flutter test test/text/pipeline/text_pipeline_test.dart` passed all 8 focused tests, including reading order, transcription, registry execution, lazy AI calls, auth headers and proxy errors [Test].
- `git diff --check` passed [Test].
- No real backend/Gemini request or physical-device test was run.
- No separate `docs/evidence/` artifact was created; test coverage is in `app/test/text/pipeline/text_pipeline_test.dart`.

## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | no | Internal text processing interface only; no cross-lane contract changed. |
| design.md / api.md / ml.md / security.md / testing.md | no | `setup.md` documents the backend origin and auth configuration; this study note is linked from `docs/README.md`. |

## 11. Sources
1. NexLens, `docs/product.md`, Text domain outputs, citing Brief §2 and SRS §2.2.2.1.
2. NexLens, `docs/security.md`, Gemini credentials and backend secret boundary, citing SRS NFR-22 and HLD §7.6.
3. NexLens, `backend/app/routers/gemini.py`, authenticated `/v1/gemini/generate` route.
4. NexLens, `backend/app/schemas/proxy.py`, Gemini request and response schema.
5. NexLens, `app/lib/features/text/ocr/models/ocr_result.dart`, available OCR result fields and bounding boxes.
6. NexLens, `app/test/text/pipeline/text_pipeline_test.dart`, local verification of the pipeline and proxy client.

## 12. Open Questions
- Physical-device and deployed-backend verification — TBD (owner: QA Lead / Backend Lead).