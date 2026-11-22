# Operations

CI/CD, release process, runbooks and environment records.

## What goes in here

- Environment register (dev/test/prod keys, proxy URLs, Supabase projects) — per [HLD §8.1].
- CI/CD notes as implemented by T002 [Sprint Plan §3; HLD §8.4].
- Release runbooks: build/sign/deploy steps, rollback procedures [HLD §8.4].
- Smoke-test results for external APIs (tasks T004/T005, feasibility gate 1) [Sprint Plan §3 SP00].
- Deployment verification and backup/restore results (T101) [Sprint Plan §3 SP07].

## Task map deployment (GitHub Pages)

- Source: **Settings → Pages → Deploy from a branch → `develop` / `/docs`**.
- Requires the branch on GitHub: push `docs/setup-project-docs`, PR into `develop`, merge.
- `docs/.nojekyll` keeps `task.md` served raw (no Jekyll conversion) so [../task.html](../task.html)
  can fetch it; `docs/index.html` redirects the root URL to the map.
- Private repos need GitHub Pro/Team for Pages and ruleset enforcement (Student Developer Pack
  covers the Team plan via an organisation).
- **Lifecycle (decision 2026-11-22):** this deployment is temporary and serves development only.
  After the whole development finishes (v1.0 release and final report), unpublish it
  (Settings → Pages → remove the source) and optionally move task.html / .nojekyll / index.html to
  docs/archive/. The board itself remains in the repo as docs/task.md; final-report references
  should cite repo paths (docs/task.md, docs/diagrams/), not the live URL.

## Current state

Empty — operations artifacts are produced from SP00 onwards (T002, T004, T005, T061).
