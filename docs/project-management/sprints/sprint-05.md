---
title: Sprint SP05 — Extended Features II
owner: Team Leader
status: draft
version: 0.1
last_updated: 2026-11-23
related: [../NexLens_Sprint_Plan.md, ../../diagrams/05.svg]
---

# Sprint SP05: Extended Features II

Extracted from the task plan of record
([../NexLens_Sprint_Plan.md](../NexLens_Sprint_Plan.md)); that file governs if they diverge.
Task-dependency diagram: [../../diagrams/05.svg](../../diagrams/05.svg).

**Goal:** Video, multi-image, multi-label routing, cascade integration, offline mode and privacy scrubbing.

| Task ID | Task | Description | Owner | Branch | Depends on |
|---|---|---|---|---|---|
| T063 | Multi-label routing | Return and dispatch several domains for one image | A | `Task/T063-multi-label-routing` | T051, T024 |
| T064 | Cascade integration | Integrate cascade with cost thresholds and logging | A | `Task/T064-cascade-integration` | T051, T049, T058 |
| T065 | Router evaluation run 3 | Compare all strategies; cost vs accuracy; prompt-vs-auto threshold | A | `Task/T065-router-eval-run3` | T063, T064, T052 |
| T066 | Multi-image evidence | Combine several photos of one product | B | `Task/T066-multi-image-evidence` | T053, T070 (SS) |
| T067 | Offline mode | Cached data, queued requests, offline states | B | `Task/T067-offline-mode` | T027, T053 |
| T068 | History re-query | Re-query past results using semantic search | B | `Task/T068-history-requery` | T055, T061 |
| T069 | Continuous video | Frame sampling, stable-frame selection, request throttling | C | `Task/T069-continuous-video` | T049, T058 |
| T070 | Multi-image backend | Multi-image reasoning endpoint | C | `Task/T070-multi-image-backend` | T031, T046 |
| T071 | Privacy scrubbing | On-device removal of sensitive content before upload; security review | C | `Task/T071-privacy-scrubbing` | T044, T019 |
| T072 | Video mode | Live recognition mode with freeze frame | D | `Task/T072-video-mode` | T069 (SS), T019 |
| T073 | Multi-image and multi-label UI | Capture and presentation for multiple images and domains | D | `Task/T073-multi-image-ui` | T070, T063 |
| T074 | Multi-context conversation | Grounded chat over multi-image and multi-label results | D | `Task/T074-conversation-multicontext` | T047, T073 |
| T075 | UX polish | Accessibility, error and offline states | D | `Task/T075-ux-polish` | T062, T067 (SS) |

**Task dependencies (SP05)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP05 task dependency diagram](../diagrams/sp05.svg)


**Task dependencies (SP05)** — edges run from dependency → task; dashed = (SS) start-together contract; muted chips = dependency tasks from earlier sprints; `N IN` badges show fan-in.

![SP05 task dependency diagram](../diagrams/05.svg)

## Status

Not started / In progress / Done — updated in [../../task.md](../../task.md) (current sprint only).
