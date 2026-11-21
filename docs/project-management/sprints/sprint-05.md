# Sprint SP05: Extended Features II

| | |
|---|---|
| **Document** | Sprint SP05 — Extended Features II |
| **Owner** | Team Leader |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | ../NexLens_Sprint_Plan.md, ../../diagrams/sp05.svg |


Extracted verbatim from the sprint plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md) §3); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/sp05.svg](../../diagrams/sp05.svg).

**Goal:** Video, multi-image, multi-label routing, cascade integration, offline mode and privacy scrubbing.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T066 | Multi-label routing | Return and dispatch several domains for one image | A | `Task/T066-multi-label-routing` | T054, T026 |
| T067 | Cascade integration | Integrate cascade with cost thresholds and logging | A | `Task/T067-cascade-integration` | T054, T052, T061 |
| T068 | Router evaluation run 3 | Compare all strategies; cost vs accuracy; prompt-vs-auto threshold | A | `Task/T068-router-eval-run3` | T066, T067, T055 |
| T069 | Multi-image evidence | Combine several photos of one product | B | `Task/T069-multi-image-evidence` | T056, T073 (SS) |
| T070 | Offline mode | Cached data, queued requests, offline states | B | `Task/T070-offline-mode` | T029, T056 |
| T071 | History re-query | Re-query past results using semantic search | B | `Task/T071-history-requery` | T058, T064 |
| T072 | Continuous video | Frame sampling, stable-frame selection, request throttling | C | `Task/T072-continuous-video` | T052, T061 |
| T073 | Multi-image backend | Multi-image reasoning endpoint | C | `Task/T073-multi-image-backend` | T033, T048 |
| T074 | Privacy scrubbing | On-device removal of sensitive content before upload; security review | C | `Task/T074-privacy-scrubbing` | T046, T021 |
| T075 | Video mode | Live recognition mode with freeze frame | D | `Task/T075-video-mode` | T072 (SS), T021 |
| T076 | Multi-image and multi-label UI | Capture and presentation for multiple images and domains | D | `Task/T076-multi-image-ui` | T073, T066 |
| T077 | Multi-context conversation | Grounded chat over multi-image and multi-label results | D | `Task/T077-conversation-multicontext` | T049, T076 |
| T078 | UX polish | Accessibility, error and offline states | D | `Task/T078-ux-polish` | T065, T070 (SS) |

**Task dependencies (SP05)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP05 task dependency diagram](../diagrams/sp05.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
