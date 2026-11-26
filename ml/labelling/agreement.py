"""Inter-annotator agreement (IAA) metrics for multi-label dataset manifests."""

import argparse
import json
from pathlib import Path

from pydantic import BaseModel, ConfigDict

from labelling.schema import AnnotatorSubmission, DatasetManifest, DomainLabel

DEFAULT_ALPHA_THRESHOLD = 0.75


class AgreementReport(BaseModel):
    """Summary of dual-annotator agreement on a dataset manifest."""

    model_config = ConfigDict(extra="forbid")

    paired_count: int
    exact_match_rate: float
    krippendorff_alpha: float
    threshold: float
    meets_threshold: bool
    per_domain_kappa: dict[str, float]
    disagreement_image_ids: list[str]


def _jaccard_distance(a: set[DomainLabel], b: set[DomainLabel]) -> float:
    """Compute Jaccard distance between two label sets (0.0 when both empty)."""
    if not a and not b:
        return 0.0
    union = a | b
    intersection = a & b
    return 1.0 - (len(intersection) / len(union))


def _binary_cohens_kappa(labels_1: list[bool], labels_2: list[bool]) -> float:
    """Compute Cohen's kappa for two aligned lists of binary decisions."""
    n = len(labels_1)
    if n == 0:
        return 0.0

    agree = sum(1 for x, y in zip(labels_1, labels_2, strict=True) if x == y)
    p_o = agree / n

    p1_true = sum(1 for x in labels_1 if x) / n
    p2_true = sum(1 for y in labels_2 if y) / n
    p_e = (p1_true * p2_true) + ((1.0 - p1_true) * (1.0 - p2_true))

    if p_e >= 1.0:
        return 1.0 if p_o >= 1.0 else 0.0
    return (p_o - p_e) / (1.0 - p_e)


def _krippendorff_alpha_jaccard(
    sets_1: list[set[DomainLabel]], sets_2: list[set[DomainLabel]]
) -> float:
    """Compute multi-label Krippendorff's alpha using Jaccard distance."""
    n = len(sets_1)
    if n == 0:
        return 0.0

    d_o = sum(_jaccard_distance(a, b) for a, b in zip(sets_1, sets_2, strict=True)) / n

    all_units = sets_1 + sets_2
    m = len(all_units)
    if m < 2:
        return 1.0 if d_o == 0.0 else 0.0

    total_pair_dist = 0.0
    for i in range(m):
        for j in range(i + 1, m):
            total_pair_dist += _jaccard_distance(all_units[i], all_units[j])
    d_e = (2.0 * total_pair_dist) / (m * (m - 1))

    if d_e == 0.0:
        return 1.0 if d_o == 0.0 else 0.0
    return 1.0 - (d_o / d_e)


def _submissions_match(a: AnnotatorSubmission, b: AnnotatorSubmission) -> bool:
    """Return True when two annotators match on domains and protocol flags."""
    return (
        a.domains == b.domains
        and a.is_labelable == b.is_labelable
        and a.is_handwritten_negative == b.is_handwritten_negative
        and a.is_general_fallback == b.is_general_fallback
    )


def compute_agreement(
    manifest: DatasetManifest,
    threshold: float = DEFAULT_ALPHA_THRESHOLD,
) -> AgreementReport:
    """Compute exact-match rate, Krippendorff's alpha, and per-domain Cohen's kappa."""
    paired = [r for r in manifest.records if r.annotator_2 is not None]
    if not paired:
        raise ValueError(
            "At least one dual-annotated record is required to compute agreement"
        )

    disagreement_ids: list[str] = []
    sets_1: list[set[DomainLabel]] = []
    sets_2: list[set[DomainLabel]] = []

    for record in paired:
        assert record.annotator_2 is not None
        a1 = record.annotator_1
        a2 = record.annotator_2
        sets_1.append(set(a1.domains))
        sets_2.append(set(a2.domains))
        if not _submissions_match(a1, a2):
            disagreement_ids.append(record.image_id)

    exact_matches = len(paired) - len(disagreement_ids)
    exact_match_rate = exact_matches / len(paired)
    alpha = _krippendorff_alpha_jaccard(sets_1, sets_2)

    per_domain_kappa: dict[str, float] = {}
    for domain in DomainLabel:
        l1 = [domain in s for s in sets_1]
        l2 = [domain in s for s in sets_2]
        per_domain_kappa[domain.value] = round(_binary_cohens_kappa(l1, l2), 4)

    return AgreementReport(
        paired_count=len(paired),
        exact_match_rate=round(exact_match_rate, 4),
        krippendorff_alpha=round(alpha, 4),
        threshold=threshold,
        meets_threshold=alpha >= threshold,
        per_domain_kappa=per_domain_kappa,
        disagreement_image_ids=disagreement_ids,
    )


def main(argv: list[str] | None = None) -> int:
    """CLI entry point to evaluate inter-annotator agreement on a manifest."""
    parser = argparse.ArgumentParser(
        description="Compute inter-annotator agreement on a NexLens DatasetManifest."
    )
    parser.add_argument(
        "--manifest", required=True, type=Path, help="Path to manifest JSON."
    )
    parser.add_argument(
        "--threshold",
        type=float,
        default=DEFAULT_ALPHA_THRESHOLD,
        help="Minimum acceptable Krippendorff's alpha (default: 0.75).",
    )
    args = parser.parse_args(argv)

    manifest = DatasetManifest.model_validate_json(
        args.manifest.read_text(encoding="utf-8")
    )
    report = compute_agreement(manifest, threshold=args.threshold)
    print(json.dumps(report.model_dump(), indent=2))
    return 0 if report.meets_threshold else 1


if __name__ == "__main__":
    raise SystemExit(main())
