# Operations

CI/CD, release process, runbooks and environment records.

## What goes in here

- Environment register (dev/test/prod keys, proxy URLs, Supabase projects) — per [HLD §8.1].
- CI/CD notes as implemented by T002 [Sprint Plan §3; HLD §8.4].
- Release runbooks: build/sign/deploy steps, rollback procedures [HLD §8.4].
- Smoke-test results for external APIs (tasks T003/T004, feasibility gate 1) [Sprint Plan §3 SP00].
- Deployment verification and backup/restore results (T093) [Sprint Plan §3 SP07].

## Task map deployment (GitHub Pages — Actions-based)

- Source: **Settings → Pages → Build and deployment → Source: GitHub Actions** (do NOT use
  "Deploy from a branch" — that publishes the whole docs/ tree, including the specification PDFs).
- Workflow: `.github/workflows/deploy-taskmap.yml` — on pushes to `develop` that change
  `docs/task.md` / `docs/task.html` it publishes **only** those two files (plus a root redirect),
  so the specifications and other documentation are never served. Manual run: Actions →
  "Deploy task map" → Run workflow (run it once right after switching the source).
- Site: `https://<owner>.github.io/NexLens/task.html` — badge shows "Live · task.md".
- Requires the branch on GitHub: push `docs/setup-project-docs`, PR into `develop`, merge.
- Private repos need GitHub Pro/Team for Pages and ruleset enforcement (Student Developer Pack
  covers the Team plan via an organisation); Pages visibility can be limited to collaborators.
- **Lifecycle (decision 2026-11-22):** this deployment is temporary and serves development only.
  After the whole development finishes (v1.0 release and final report), unpublish it
  (Settings → Pages → remove the source) and optionally move task.html / .nojekyll / index.html to
  docs/archive/. The board itself remains in the repo as docs/task.md; final-report references
  should cite repo paths (docs/task.md, docs/diagrams/), not the live URL.

## Current state

Empty — operations artifacts are produced from SP00 onwards (T002, T003, T004, T058).
