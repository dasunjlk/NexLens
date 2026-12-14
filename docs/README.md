# Documentation Index

Owner and status per file. Owners are roles (names TBD until assigned) [Sprint Plan §1];
statuses are draft / in review / approved. Every doc carries the standard header
[project-structure §3; AGENTS.md].

## Reading order (sources of truth)

1. [AGENTS.md](../AGENTS.md) (rulebook) → 2. [product.md](product.md) → 3.
[specifications/](specifications/) (SRS, HLD, AI/ML PDFs) → 4. [design.md](design.md) → 5.
[decisions.md](decisions.md). If sources conflict, stop and ask — never resolve silently
[AGENTS.md]. Conflicts found during this scaffold are listed in [product.md](product.md) §4.3,
[design.md](design.md) §Conflicts, [ml.md](ml.md) §Conflicts and [decisions.md](decisions.md).

## docs/ root

| File | Owner | Status | What it holds |
|---|---|---|---|
| [README.md](README.md) | Team Leader | draft | This index |
| [product.md](product.md) | Product Owner | draft | Vision, users, five domains, scope/out-of-scope, success measures, feasibility gates |
| [design.md](design.md) | System Architect | draft | Architecture, modules, I1–I7 contracts, data design summary |
| [ml.md](ml.md) | AI Lead | draft | Router strategies, dataset plan, labelling, model table, metrics, versioning |
| [api.md](api.md) | Backend Lead | draft | Proxy capabilities, external service contracts, data contracts |
| [security.md](security.md) | Security Lead | draft | Data classification, auth, secrets, privacy of captures, threat list |
| [testing.md](testing.md) | QA Lead | draft | Strategy by level, FR→test traceability, coverage gates, device matrix |
| [decisions.md](decisions.md) | System Architect | draft | ADR-01…12 + template |
| [risks.md](risks.md) | Project Manager | draft | Risk register R1…R17 |
| [task.md](task.md) | Team Leader | draft | Current sprint board (SP00) |
| [changelog.md](changelog.md) | Team Leader | draft | Release and docs changes |
| [setup.md](setup.md) | DevOps Lead | draft | Prerequisites, environments, build/run/test commands |
| [git-workflow.md](git-workflow.md) | Team Leader | approved (team source) | Branching, commits, PR template, review rules (copied as-is) |
| [glossary.md](glossary.md) | Team Leader | draft | Domain and technical terms |
| [task.html](task.html) | Team Leader | tool | Interactive task map — renders task.md as a
visual board (dependency chains, search, owner/status filters, pan/zoom) |

## Subfolders

| Folder | Owner | Contents |
|---|---|---|
| [specifications/](specifications/) | Team Leader | [README.md](specifications/README.md) (index) · authoritative PDFs: `srs-nexlens-v1.0.pdf`, `hld-nexlens-v1.0.pdf`, `ai-ml-design-nexlens-v1.0.pdf` · [labelling-protocol.md](specifications/labelling-protocol.md) · [interface-contracts.md](specifications/interface-contracts.md) |
| [project-management/](project-management/) | Team Leader | [NexLens_Sprint_Plan.md](project-management/NexLens_Sprint_Plan.md) (plan of record) · [backlog.md](project-management/backlog.md) · [sprints/](project-management/sprints/): `sprint-00.md`, `sprint-01.md`, `sprint-02.md`, `sprint-03.md`, `sprint-04.md`, `sprint-05.md`, `sprint-06.md`, `sprint-07.md` · [retrospectives/retro-template.md](project-management/retrospectives/retro-template.md) · [meetings/meeting-minutes-template.md](project-management/meetings/meeting-minutes-template.md) |
| [diagrams/](diagrams/) | System Architect | Sprint task-dependency diagrams `sp00.svg`…`sp07.svg` (embedded in the sprint plan) with PNG copies `sp00.png`…`sp07.png` (2x), plus the overall task-dependency diagram
[`tasks-overall.svg`](diagrams/tasks-overall.svg) / [`.png`](diagrams/tasks-overall.png) referenced from [task.md](task.md) |
| [screens/](screens/) | Application & Experience Lead | Wireframes and per-screen specs (empty — pending team input) |
| [operations/](operations/) | DevOps Lead | Environments, CI/CD, runbooks, smoke-test results |
| [evidence/](evidence/) | QA Lead | Evaluation results, test reports, usability records |
| [learning/](learning/) | All members | Study cards, research notes, including [T027 study note](learning/T027_Study_Note.md), [T028 study note](learning/T028_Study_Note.md), and [T029 study note](learning/T029_Study_Note.md) |
| [references/](references/) | Team Leader | External API docs, licence register, standards |
| [archive/](archive/) | Team Leader | Superseded documents (never deleted) |

## Conventions

- Every Markdown document starts with a level-one title as its first content line, followed by its
  body. For example:

  ```markdown
  # Document title

  Opening context or summary.
  ```

- Do not add YAML frontmatter or metadata tables to document headers (team decision, 2026-11-21).
  Ownership, status and version are tracked centrally in the index above; `kebab-case.md`
  filenames [project-structure §3].
- IDs: FR-xx, NFR-xx, IR-xx, DR-xx, UCS-xx (SRS); I1–I7 (interfaces); ADR-nn (decisions);
  R# (risks); TC-### (test cases); T### (tasks, numbered sequentially without gaps); SPxx (sprints); B-## (backlog).
- Unknowns are written as `TBD (owner: <role>)` and listed under Open Questions in the file
  [AGENTS.md].
