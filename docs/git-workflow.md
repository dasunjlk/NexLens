# Git Workflow — NexLens

| | |
|---|---|
| **Document** | Git Workflow |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | AGENTS.md, docs/task.md |


## 1. Branching Strategy

| Branch | From | Merges into | Purpose |
|---|---|---|---|
| `main` | — | — | Release-ready, tagged (`vX.Y.Z`). Protected. |
| `develop` | `main` | `main` (via release) | Integration branch. Protected. |
| `feature/sN-<name>` | `develop` | `develop` | One sprint task = one branch |
| `fix/sN-<name>` | `develop` | `develop` | Non-urgent bug fix |
| `docs/<purpose>` | `develop` (`main` only for initial setup) | `develop` | Documentation-only changes |
| `hotfix/<name>` | `main` | `main` + `develop` | Urgent production fix |
| `release/<version>` | `develop` | `main` + `develop` | Stabilisation, bug fixes only |
| `experiment/sN-<name>` | `develop` | never merged | ML/eval experiments; promote via a feature branch |

### Rules
- **One task = one branch**, containing only that task's work.
- **Naming:** lowercase, hyphenated, sprint number + feature. No member names or letters. Example: `feature/s4-tts`.
- **Docs branches:** `docs/<purpose-or-reason>`, lowercase, hyphenated, no sprint number. Example: `docs/setup-project-docs`, `docs/update-api-spec`. Documentation-only changes; use `docs` as the commit type.
- Never push directly to `main` or `develop`.
- Rebase on `develop` before opening a PR. Keep branches short-lived (≤ 1 sprint).
- Merge strategy: **squash** into `develop`; **merge commit** into `main`.
- Delete the branch after merge.
- The Team Leader manages GitHub: branch protection, merges to `main`, tags, releases.

### Branch protection (`main`, `develop`)
PR required · ≥ 1 approval · CI green · branch up to date · no force-push.

## 2. Commit Message Format

Conventional Commits:

```
<type>(<scope>): <imperative summary, ≤ 72 chars>

<optional body: what and why>

Refs: #<issue-id>
```

**Types:** `feat` `fix` `docs` `refactor` `test` `perf` `chore` `ci` `build` `model`

**Scopes:** `router` `capture` `text` `product` `food` `flora` `equation` `chat` `history` `api` `ml` `ui` `infra`

**Examples**
```
feat(router): add multi-label domain scoring
fix(product): handle missing nutrition fields
docs(design): update I2 interface contract
model(ml): retrain classifier on v2 dataset
```

**Rules:** one logical change per commit · imperative mood · no "WIP" on shared branches · no secrets · always reference an issue.

## 3. Pull Request Description

**Title:** same format as a commit: `type(scope): summary`

```markdown
## Summary
What this PR does and why (2–3 lines).

## Linked Issue / Task
Closes #<id> · Sprint <N> · Task <ID>

## Type of Change
- [ ] feat  - [ ] fix  - [ ] refactor  - [ ] docs  - [ ] test  - [ ] model  - [ ] chore

## Changes
- 
- 

## Dependencies
Depends on: PR/branch #<id> (or "none")
Interfaces affected (I1–I7): none / <list> (other-side owner approval needed)

## How Tested
- [ ] Unit tests  - [ ] Widget/integration tests  - [ ] Real device (model: ____)
Steps / results:

## Screenshots (UI changes)
Before | After

## ML Changes (if any)
Dataset version · metrics vs baseline · experiment run link

## Checklist
- [ ] Follows coding standards; lint and CI pass
- [ ] Coverage gate met
- [ ] No secrets, debug code or unresolved TODOs
- [ ] Docs updated (task / design / api / ml / security / testing / changelog as applicable)
- [ ] Rebased on `develop`; PR < 400 lines
```

## 4. Review Rules
- ≥ 1 reviewer; the author cannot self-approve.
- Interface changes also need approval from the owner of the other side.
- Review within 24 h; resolve all comments before merge.
