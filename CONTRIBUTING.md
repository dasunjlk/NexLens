# Contributing

| | |
|---|---|
| **Document** | Contributing to NexLens |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | AGENTS.md, docs/git-workflow.md, docs/task.md |


1. Read [AGENTS.md](AGENTS.md) before any task — it defines sources of truth, hard scope
   boundaries, code rules and the Definition of Done [AGENTS.md].
2. Work only on items in the current sprint board ([docs/task.md](docs/task.md)) [AGENTS.md].
3. One task is one branch, named `Task/T<ID>-<feature-name>`; never push directly to `main` or
   `develop` [docs/git-workflow.md §1; Sprint Plan §1].
4. Use Conventional Commits and the pull-request template
   ([docs/git-workflow.md §2–3](docs/git-workflow.md); [.github/PULL_REQUEST_TEMPLATE.md](.github/PULL_REQUEST_TEMPLATE.md)).
5. Every change ships with tests; the coverage gate (≥ 80% on core modules) applies from the first
   sprint [AGENTS.md; SRS NFR-60].
6. Update the affected docs in the same PR as the code change [AGENTS.md; project-structure §3].
7. Definition of Done: acceptance criteria met; lint/tests/CI pass; reviewed; docs updated; tested
   on a real device [AGENTS.md].
