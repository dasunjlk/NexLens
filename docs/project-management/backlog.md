# Backlog

| | |
|---|---|
| **Document** | Backlog |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | NexLens_Sprint_Plan.md, sprints/, ../task.md |


The sprint plan ([NexLens_Sprint_Plan.md](NexLens_Sprint_Plan.md)) is the single scheduling source:
it assigns every task `T###` to a sprint with owners and dependencies [Sprint Plan §1–3]. This file
defines the backlog format and lists deferred items not yet given a sprint slot.

## Item format

| Field | Rule |
|---|---|
| ID | `B-##` (backlog entry, never reused; converted to `T###` when scheduled into a sprint) |
| Title | Short imperative name |
| Source | Requirement or document citation (e.g. [SRS FR-49]) |
| Priority | High (core baseline) / Medium ([E] extended) / Low (MAY) — per [SRS §3 prioritization] |
| Status | Unscheduled / Scheduled (→ sprint + task ID) / Done |

## Deferred (unscheduled) items

Core-baseline requirements are all scheduled through SP00–SP07 via the sprint plan [Sprint Plan §3];
items below are extended features [E] or open decisions awaiting a scope ruling.

| ID | Item | Source | Priority | Status |
|---|---|---|---|---|
| B-01 | Google Play distribution (AAB) if required by the supervisor | HLD OI-15; HLD §8.2 | Low | Unscheduled |
| B-02 | Offer-enrichment provider integration — depends on provider selection or scope drop | HLD OI-03; SRS FR-50 | Medium ([E]) | Unscheduled (T030/T042 cover prototyping) |
| B-03 | Continuous-video energy measurement per hour | SRS NFR-15 (SHOULD, target TBD) | Low | Unscheduled |
| B-04 | Multilingual language list beyond English | SRS FR-43 [E]; C-13 | Medium ([E]) | Blocked on language list decision |
| B-05 | App tutorial / onboarding flow beyond in-app help text | SRS §2.6 App tutorial; T104 covers help text | Low | Unscheduled |

New entries are added only from cited sources with change control [SRS §1.4.2 Change Control];
never invented [AGENTS.md].
