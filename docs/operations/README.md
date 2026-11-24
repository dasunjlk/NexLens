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
- Fallback: `docs/index.html` redirects the site root to `task.html`, including if the repository
  setting is accidentally changed back to branch deployment. It does not replace the required
  GitHub Actions source, which is what prevents direct publication of other documentation files.
- Workflow: `.github/workflows/deploy-taskmap.yml` — on pushes to `develop` that change
  `docs/task.md` / `docs/task.html` it publishes **only** `task.html` (plus a root redirect).
  The map uses its embedded task snapshot, so `task.md` and the rest of `docs/` are not deployed.
  The workflow validates the artifact contains exactly those two files and checks the Pages API
  before deployment, failing if the repository setting has drifted away from GitHub Actions.
- The Pages source setting is repository configuration, not controlled by this workflow. If it is
  set to "Deploy from a branch", GitHub continues publishing the whole `docs/` directory even when
  the Actions workflow succeeds. After switching the source to "GitHub Actions", manually run
  Actions → "Deploy task map" → Run workflow to replace the branch-based site.
- Site: `https://<owner>.github.io/NexLens/task.html` — the map shows its embedded snapshot.
- Requires the branch on GitHub: push `docs/setup-project-docs`, PR into `develop`, merge.
- Private repos need GitHub Pro/Team for Pages and ruleset enforcement (Student Developer Pack
  covers the Team plan via an organisation); Pages visibility can be limited to collaborators.
- **Lifecycle (decision 2026-11-22):** this deployment is temporary and serves development only.
  After the whole development finishes (v1.0 release and final report), unpublish it
  (Settings → Pages → remove the source) and optionally move task.html / .nojekyll / index.html to
  docs/archive/. The board itself remains in the repo as docs/task.md; final-report references
  should cite repo paths (docs/task.md, docs/diagrams/), not the live URL.

## Current state

- [Product API smoke report, 2026-11-23](product-api-smoke-2026-11-23.json): Open Food Facts
  and Open Library both returned HTTP 200 with JSON from the local developer workstation. The
  report tests that workstation's egress only; no development deployment egress region was
  configured, so reachability from it remains unverified. Published limits and licensing are
  recorded in [product API terms](../references/product-api-terms.md).
- [Platform API smoke report, 2026-11-24](platform-api-smoke-2026-11-24.json): Script `scripts/platform_api_smoke.py` executed successfully. In the absence of environment credentials (`PLANTNET_API_KEY`, `GEMINI_API_KEY`, `SUPABASE_URL`/`SUPABASE_ANON_KEY`, `BACKEND_BASE_URL`), all providers report safely as unconfigured without making unauthorized network calls or leaking secrets.
