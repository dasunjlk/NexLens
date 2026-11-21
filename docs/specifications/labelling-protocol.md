# Labelling Protocol

| | |
|---|---|
| **Document** | Labelling Protocol |
| **Owner** | AI Lead |
| **Status** | Draft |
| **Version** | 0.1 |
| **Last updated** | 2026-11-21 |
| **Related** | ../ml.md, ../product.md, interface-contracts.md |


Feasibility gate 3: a written definition of the correct domain for ambiguous subjects, agreed
**before any annotation takes place** [Brief §7; HLD OI-06]. This file is the protocol skeleton;
the definitions below are constraints already fixed by the sources, and the remaining decisions are
**TBD (owner: AI Lead)** until the team agrees them.

## Fixed by the sources

- Each image receives one or more domain labels (multi-label), because a single image may belong to
  multiple domains (e.g. cereal box = Product + Text + Food) [AI/ML §6.3; SRS §2.2.2.6].
- Possible domain labels: Product, Text, Food, Equation, Flora and Fauna [AI/ML §6.3].
- Two independent annotators label the evaluation benchmark; inter-annotator agreement is computed;
  disagreements are discussed before labels are finalised; standard guidelines and periodic quality
  checks apply [AI/ML §6.3; SRS FR-118].
- The ground-truth domain for ambiguous objects is decided by this protocol [SRS §2.2.2.6].
- The evaluation dataset must record, per image: both annotators' labels, ground-truth domain and
  image source [SRS DR-12].
- A small number of handwritten samples may exist only as negative samples to test detection of
  unsupported handwriting; they are never recognition training data [AI/ML §6.1].
- General description is a fallback, not a sixth domain — it therefore has no ground-truth label
  [SRS §2.2.2.6; AI/ML §1.2].

## TBD (owner: AI Lead) — to be agreed before annotation starts

1. Tie-break rules per ambiguous archetype (menu, cereal box, textbook page, seed packet) [Brief §3].
2. Minimum crop/quality criteria for an image to be labelable [AI/ML §6.2 variations list].
3. Whether "general description" cases are excluded from the benchmark or labelled as multi-domain.
4. Agreement metric and the minimum acceptable agreement score [AI/ML §6.3 — metric value TBD].
5. Label tool and export format (Label Studio is the planned tool [HLD §5.6]).
6. Dataset provenance and consent records per image source [Brief §7 gate 5; SRS C-20; HLD OI-05].

## Open Questions

- All six TBD items above; none may be invented — they require a team decision recorded here with a
  date [AGENTS.md].
