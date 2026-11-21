# Interface Contracts (I1–I7)

| | |
|---|---|
| **Document** | Interface Contracts (I1–I7) |
| **Owner** | System Architect |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | ../design.md, ../api.md |


SRS IR-42 requires the data contract for I1–I7 to specify field names, data formats and confidence
values, agreed between the owners of both sides [SRS IR-42]; exact field-level contracts are open
item OI-13 [HLD App. B]. This file tracks that agreement. The interface topology below is fixed by
the sources [SRS §2.1.2; HLD §2.3.2]; the field tables are **TBD (owner: System Architect)**.

| ID | Source → Target | Agreed content (from sources) | Field-level contract |
|---|---|---|---|
| I1 | Capture and Perception → Routing | Scene data, object and text-region crops, quality score, context envelope [HLD §2.3.2] | TBD — owner: System Architect with SS1/SS4 owners |
| I2 | Routing → Visual Recognition | Object crops, optional video clip, dispatch flags [HLD §2.3.2] | TBD |
| I3 | Routing → Language Recognition | Text-region crops, image plus added text for multi-input queries [HLD §2.3.2] | TBD |
| I4 | Language → Visual Recognition | Fused image-text query for retrieval [HLD §2.3.2] | TBD |
| I5 | Visual Recognition → Routing | Verified visual candidates with scores, video queries [HLD §2.3.2] | TBD |
| I6 | Language Recognition → Routing | Entity and text candidates, structured entities, translation overlay (bypasses ranking) [HLD §2.3.2] | TBD |
| I7 | Capture and Perception → UI | Tracking anchors and barcode action chips (stay on device) [HLD §2.3.2] | TBD |

## Constraints the contracts must satisfy

- Router output contract: ranked candidate domains with calibrated confidence values, or an
  unresolved result when none meets the configurable threshold [SRS IR-40].
- Every pipeline implements the common interface: image (or crops) and context in → structured
  result with confidence and data source out; pipelines are registered with the router [SRS IR-39].
- Conversation interface: stored result + image/question in → grounded answer including uncertainty
  [SRS IR-41].
- Contracts are typed schemas checked by contract tests in CI from the first sprint, using recorded
  fixtures [HLD §8.4, §9.3; NFR-61].
- Interface changes need approval from the owner of the other side [git-workflow §4].

## Confidence value convention

TBD (owner: System Architect) — sources require calibrated confidence values comparable to the
router threshold [SRS App. A "Calibrated confidence"; AI/ML §4.5 temperature scaling].
