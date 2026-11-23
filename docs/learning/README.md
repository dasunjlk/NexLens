# Learning Folder
 
Every sprint task has one **study note**: a short, evidence-based record of what the owner learned before and while building it. Notes let teammates understand a component without re-researching it, and feed the report (design rationale, literature, decisions).
 
## 1. Rules
 
| Item | Rule |
|---|---|
| Location | `docs/learning/sNN-<task-name>.md` (e.g. `s04-tts.md`), matching the task branch `feature/s04-tts` |
| Owner | The member who owns the task. One note per task. |
| When | Draft **before** coding (sections 1–6). Complete **after** the task (sections 7–9). |
| Length | 1–3 pages. Prefer tables and bullets. No filler. |
| Evidence | Every non-trivial claim carries a source tag (section 3 below). Unverifiable claims are marked, never presented as fact. |
| Honesty | Do not invent metrics, versions, APIs or citations. Use `TBD (owner)` for unknowns. |
| Review | Reviewed in the task's PR (1 reviewer) and linked from `docs/README.md`. |
| Status | `draft` → `review` → `approved`. Superseded notes move to `docs/archive/`. |
 
## 2. Evidence tags
 
Place one tag after each claim in sections 3–5.
 
| Tag | Meaning |
|---|---|
| `[Doc]` | Stated in official documentation or a paper (cite in section 9) |
| `[Test]` | Verified by an experiment or test we ran (link evidence in `docs/evidence/`) |
| `[Inferred]` | Reasoned from other facts; not directly confirmed |
| `[Reported]` | Single secondary source (blog, forum, one report); verify before relying on it |
 
## 3. Template
 
Copy everything below into a new file and fill every section. If a section does not apply, write `N/A — <reason>`.
 
````markdown
---
title: <Task name> — Study Note
task_id: <e.g. S04-T03>
sprint: <N>
branch: feature/sNN-<name>
owner: <member>
status: draft | review | approved
version: 0.1
last_updated: <YYYY-MM-DD>
related_docs: [design.md, ml.md, api.md]
requirements: [FR-xx, NFR-xx]
interfaces: [I1–I7 affected, or none]
---
 
# <Task name>
 
## 1. Purpose
- Problem this task solves (2–3 lines).
- Where it sits in the system (component, pipeline stage, upstream/downstream).
- Linked requirements and the domain(s) it serves.
 
## 2. Scope
- In scope for this task:
- Explicitly out of scope (cite the project's out-of-scope list where relevant):
 
## 3. Concepts and How It Works
- Key concepts the reader needs (definition + one-line why it matters).
- Internal workings: algorithm / model / API behaviour, step by step.
- Parameters and defaults that matter. Tag every claim (`[Doc]`, `[Test]`, `[Inferred]`, `[Reported]`).
 
## 4. Inputs and Outputs
| Direction | Name | Format / type | Size / range | Notes (confidence values, errors) |
|---|---|---|---|---|
| In | | | | |
| Out | | | | |
 
## 5. Options Considered
| Option | Pros | Cons | Cost / latency / licence | Verdict |
|---|---|---|---|---|
| A | | | | |
| B | | | | |
 
## 6. Decision
- **Chosen approach:** KEEP / MODIFY / REPLACE / ADD (pick one) — <name>
- **Reason:** tied to requirements, constraints (device, cost, privacy, time) and evidence.
- **ADR:** link to `decisions.md#ADR-nnn` if the decision is significant.
 
## 7. Implementation Notes
- Dependencies (packages, models, services, other tasks) with versions and licences.
- Configuration (thresholds, keys by name only, flags). Never record secrets.
- Gotchas and fixes encountered during the work.
- Link to the PR(s) and key code paths.
 
## 8. Limits and Risks
- Failure modes and what happens at low confidence or on error.
- Accuracy, latency, memory, battery, cost observations (with `[Test]` evidence).
- Privacy or security implications (cross-check `security.md`).
- Open risks added to `risks.md` (IDs).
 
## 9. Verification and Evidence
- How this was tested (unit / fixture / device) and the result.
- Links to files in `docs/evidence/`.
- What remains unverified.
 
## 10. Interface and Doc Impact
| Item | Changed? | Who must agree / what was updated |
|---|---|---|
| Interfaces I1–I7 | yes / no | |
| design.md / api.md / ml.md / security.md / testing.md | yes / no | |
 
## 11. Sources
Numbered list: author/organisation, title, URL or file, access date.
Mark anything that could not be verified.
 
## 12. Open Questions
- TBD items with an owner.
````
 
## 4. Quality Checklist (before marking `review`)
 
- [ ] Header complete; filename and branch match the task.
- [ ] Every section filled or marked `N/A — <reason>`.
- [ ] Every claim in sections 3–5 has an evidence tag; every `[Doc]` appears in Sources.
- [ ] Decision stated clearly with reasons, and an ADR linked if significant.
- [ ] No invented numbers, versions or citations; unknowns marked `TBD`.
- [ ] Interface and doc impact filled, and affected docs updated in the same PR.
- [ ] No secrets, personal data or user images included.
- [ ] Readable by a teammate who has not worked on the task.
## 5. Writing Guidelines
 
- State the conclusion first, then the support.
- Prefer a table over a paragraph when comparing options.
- Define a term once, on first use, and add it to `glossary.md` if it will recur.
- Quote sparingly (short phrases only); paraphrase and cite.
- Use diagrams when structure matters (Mermaid is fine); store images in `docs/evidence/`.
 
