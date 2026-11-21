# Evidence

| | |
|---|---|
| **Document** | Evidence |
| **Owner** | QA Lead |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | ../testing.md, ../ml.md |


Evaluation results, test reports and demo captures that back the claims made in the docs.

## What goes in here

- Evaluation-harness outputs: accuracy, per-domain confusion matrices, latency and cost per
  strategy, threshold analysis [SRS FR-113–115; HLD §8.5].
- Test reports per sprint (coverage gate results, device-matrix runs) [SRS §6.6].
- Usability session records (SUS scores, task success) [SRS NFR-44].
- Labelled-dataset manifests and inter-annotator agreement reports [SRS DR-12; AI/ML §6.3].
- Demo captures/screenshots — **never real user data** [HLD §8.1; AGENTS.md].

## Current state

Empty — first evidence lands with T011/T038 (eval harness, router baseline run) [Sprint Plan §3].
