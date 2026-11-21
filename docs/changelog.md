# Changelog

| | |
|---|---|
| **Document** | Changelog |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | task.md, project-management/NexLens_Sprint_Plan.md |


App releases are tagged `v<sprint>` at sprint end [Sprint Plan §1]; release notes per release are
also delivered with the APK [SRS §2.6 Release notes].

## [0.1.0] — 2026-11-21 (documentation scaffold, branch `docs/setup-project-docs`)

### Added
- Repository scaffold per project-structure.md: `app/`, `backend/`, `ml/`, `scripts/`, `.github/`
  (PR template, issue templates, CODEOWNERS owners-TBD, workflows placeholder) with placeholders
  for code files arriving in T007/T018.
- Root guides: `AGENTS.md` (copied from the team's Agent.md), `CLAUDE.md` (one line), `README.md`,
  `CONTRIBUTING.md`.
- Documentation set: `docs/` index, product, design, ml, api, security, testing (traceability),
  decisions (ADR-01…12), risks (R1…17), task board, changelog, setup, glossary, git-workflow.
- Specifications imported to `docs/specifications/`: SRS v1.0, HLD v1.0, AI/ML Design v1.0 (PDF),
  plus labelling-protocol and interface-contracts stubs.
- Project management: sprint plan v1.1 moved to `docs/project-management/` (image links adjusted to
  the new location), sprint files `sprint-00…07`, backlog format, retro and meeting templates.
- Sprint task-dependency diagrams SP00–SP07 in `docs/diagrams/` (SVG, per the diagram-design skill).

### Changed
- Documentation header format: a visible metadata table (Document, Owner, Status, Version,
  Last updated, Related) directly under each title — matching the team's sprint-plan / SRS house
  style — replacing YAML frontmatter (which GitHub renders as an unfamiliar key-value table).

### Unreleased (code)
- Application, backend and ML code: not started — Flutter scaffold is task T007 (SP01), proxy T018
  (SP01) [Sprint Plan §3].
