---
name: Task
about: A sprint task or piece of work (use the task ID from the sprint plan)
title: "Task T<NNN>: <short name>"
labels: ["task"]
---

## Task
- **Task ID:** T<NNN> (from [docs/project-management/NexLens_Sprint_Plan.md](../docs/project-management/NexLens_Sprint_Plan.md))
- **Sprint:** SP<NN>
- **Owner:** <A | B | C | D — placeholder until names are assigned>
- **Branch:** `Task/T<NNN>-<feature-name>` [Sprint Plan §1]

## Description
What must be done and why. Cite the source requirement(s), e.g. [SRS FR-45].

## Linked requirements
FR-xx / NFR-xx / IR-xx / DR-xx (leave "—" for infrastructure-only tasks).

## Acceptance criteria / Definition of Done
- [ ] Acceptance criteria met; lint/tests/CI pass [AGENTS.md]
- [ ] Coverage gate met [AGENTS.md; SRS NFR-60]
- [ ] Docs updated in the same PR [AGENTS.md]
- [ ] Tested on a real device (where applicable) [AGENTS.md]
