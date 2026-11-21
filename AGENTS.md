# AGENTS.md — NexLens (Team Cyclops)

## Project
Mobile app that identifies what the camera sees, infers the recognition domain automatically
(text, packaged product, prepared food, flora/fauna, equation), returns a structured result, and
supports grounded follow-up chat. Research focus: domain inference accuracy and the optimal
fallback when confidence is low. Single-frame capture, English, printed subjects only.

## Source of truth (read in this order before any task)
1. docs/product.md  2. docs/specifications/ (SRS, HLD, AI-ML)  3. docs/design.md  4. docs/decisions.md
If sources conflict, stop and ask. Never resolve silently.

## Hard boundaries (out of scope)
Cloud sync/multi-device accounts beyond agreed auth, custom model training beyond agreed plan,
continuous video, handwriting, non-English, commerce/price comparison. Do not add these.

## Process
Agile Scrum, 2-week sprints. Work only on items in the current sprint (docs/task.md).
Branching: main / develop / feature|fix|hotfix|release|experiment. Never push to main or develop.
Commits: Conventional Commits  type(scope): summary  + "Refs: #issue".
PRs: template required, min 1 human reviewer, CI green, <400 lines.

## Code rules
- Flutter/Dart: Effective Dart, Riverpod, feature-first folders, no logic in widgets.
- Python: PEP 8, black, ruff, mypy, Pydantic schemas, config via env.
- Every pipeline implements the common pipeline interface; no special-casing.
- Thresholds and keys live in config, never hard-coded. Never commit secrets.
- Tests with every change; coverage gate ≥80% on core modules.

## Definition of Done
Acceptance criteria met; lint/tests/CI pass; reviewed; docs updated (task, design, api, ml,
security, testing, decisions, changelog as applicable); tested on a real device.

## Documentation rules
Every doc has the standard header. Update docs in the same PR as the code change.
Mark unknowns as TBD with an owner; never invent facts, metrics, APIs or citations.
Cite the source section (e.g. "SRS §3.2") for every requirement-derived statement.

## Agent behaviour
- Plan first, then implement. State assumptions explicitly.
- Smallest change that satisfies the task; do not refactor unrelated code.
- Ask when requirements are ambiguous; do not guess.
- Never log or store user images or personal data beyond the design.
- Finish with: what changed, files touched, tests run, open questions.

## Commands
(setup, run, test, lint commands — fill in from docs/setup.md)