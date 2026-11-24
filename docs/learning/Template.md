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
