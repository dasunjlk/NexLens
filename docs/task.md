# Sprint Board

| | |
|---|---|
| **Document** | Sprint Board |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | project-management/NexLens_Sprint_Plan.md, project-management/sprints/sprint-00.md, product.md |


The plan of record is [project-management/NexLens_Sprint_Plan.md](project-management/NexLens_Sprint_Plan.md)
(v1.1, untouched copy of the team's plan; per-sprint files live in
[project-management/sprints/](project-management/sprints/)). This board mirrors the **current sprint
only** and is updated as tasks move.

**Current sprint:** SP00 — Setup, 19 Nov – 22 Nov 2026 (day 3 of 4) [Sprint Plan §2].
**Next:** SP01 — Walking Skeleton, 23 Nov – 4 Dec 2026 [Sprint Plan §2].

## SP00 board

Owners A–D are placeholders to be replaced with real names [Sprint Plan §1]. Statuses as of
2026-11-21.

| ID | Task | Owner | Status | Linked requirements | DoD checklist |
|---|---|---|---|---|---|
| T001 | Repository setup | A | In progress — repo created (`main` + `docs/setup-project-docs`); PR template, issue templates, CODEOWNERS (owners TBD) and branch-protection config delivered by this docs PR; protection rules applied on GitHub | — (infrastructure) | [x] repo created · [x] PR/issue templates · [ ] branch protection verified · [ ] CODEOWNERS names |
| T002 | CI pipeline | A | Not started | NFR-62, NFR-60 | Acceptance criteria met; CI green on this repo; docs updated [AGENTS.md] |
| T004 | Product API check | B | Not started | IR-31, IR-32, FR-45–48; gate 1 | Smoke-test scripts + recorded results in [operations/](operations/) |
| T005 | Platform API check | C | Not started | IR-33, IR-34, IR-55, IR-56; gate 1 | Smoke-test scripts + recorded results in [operations/](operations/) |
| T006 | Contract draft v0 | C | Not started | IR-39–42, FR-35 | Draft schema + pipeline interface circulated to A and D |
| T007 | Flutter scaffold | D | Not started | IR-27, NFR-59 | Scaffold builds; lint rules active; folder tree per project-structure |

Shared Definition of Done: code reviewed and merged via PR (≥ 1 reviewer), tests passing in CI,
coverage gate met [Sprint Plan §1; AGENTS.md].

## Completed in this cycle (documentation)

- Repository documentation scaffold: `docs/` tree per project-structure.md, specification PDFs
  imported, sprint plan moved to [project-management/](project-management/), sprint task-dependency
  diagrams in [diagrams/](diagrams/) (branch `docs/setup-project-docs`). See [changelog.md](changelog.md).

## Blocked / decisions needed

- CF-1 scope ruling (extended features) before SP04/SP05 items are firmed up — owner: Product Owner
  ([product.md](product.md) §4.3).
- Gate owners for cost ceiling (OI-02), ethics (OI-05), device set (OI-08) before SP02 benchmark
  work ([product.md](product.md) §7).
