# NexLens

| | |
|---|---|
| **Document** | NexLens Repository README |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | AGENTS.md, docs/README.md, docs/setup.md, docs/git-workflow.md |


NexLens (Team Cyclops) is a context-aware visual recognition assistant for Android: the user
captures an image, the system infers the recognition domain automatically — Text, Packaged Product,
Prepared Food, Flora & Fauna, or Equation — returns a structured result for that domain, and answers
grounded natural-language follow-up questions [Brief §1; SRS §1.1, §2.2.1]. The research focus is
domain-inference accuracy and the optimal fallback behaviour when confidence is low [Brief §3].

## Start here

1. [AGENTS.md](AGENTS.md) — agent and contributor rulebook (read first) [AGENTS.md].
2. [docs/README.md](docs/README.md) — documentation index with owner and status per file.
3. [docs/product.md](docs/product.md) → [docs/specifications/](docs/specifications/) → [docs/design.md](docs/design.md) → [docs/decisions.md](docs/decisions.md) — the source-of-truth reading order [AGENTS.md].

## Quick start

TBD (owner: DevOps Lead). Prerequisites, build, run and test commands are defined in
[docs/setup.md](docs/setup.md); the Flutter scaffold and CI pipeline land with tasks T007 and T002
(SP00–SP01) per [docs/project-management/NexLens_Sprint_Plan.md](docs/project-management/NexLens_Sprint_Plan.md).

## Workflow

Branching, commit format and pull-request rules: [docs/git-workflow.md](docs/git-workflow.md)
[git-workflow §1–4]. One task is one branch named `Task/T<ID>-<feature-name>`
[docs/project-management/NexLens_Sprint_Plan.md §1].

## License

See [LICENSE](LICENSE).
