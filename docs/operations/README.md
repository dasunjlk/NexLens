# Operations

CI/CD, release process, runbooks and environment records.

## What goes in here

- Environment register (dev/test/prod keys, proxy URLs, Supabase projects) — per [HLD §8.1].
- CI/CD notes as implemented by T002 [Sprint Plan §3; HLD §8.4].
- Release runbooks: build/sign/deploy steps, rollback procedures [HLD §8.4].
- Smoke-test results for external APIs (tasks T004/T005, feasibility gate 1) [Sprint Plan §3 SP00].
- Deployment verification and backup/restore results (T101) [Sprint Plan §3 SP07].

## Current state

- [Product API smoke report, 2026-11-23](product-api-smoke-2026-11-23.json): Open Food Facts
  and Open Library both returned HTTP 200 with JSON from the local developer workstation. The
  report tests that workstation's egress only; no development deployment egress region was
  configured, so reachability from it remains unverified. Published limits and licensing are
  recorded in [product API terms](../references/product-api-terms.md).
