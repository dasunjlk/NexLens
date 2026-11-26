"""Confidence threshold sweep and prompt-vs-auto analysis (AI/ML §9; T024)."""

from labelling.schema import DatasetManifest

from evaluation.metrics import align_records_and_predictions, compute_domain_metrics
from evaluation.schemas import PredictionRecord, PredictionSet, ThresholdPoint

DEFAULT_THRESHOLDS: list[float] = [round(0.1 * idx, 2) for idx in range(1, 10)]


def apply_threshold(pred: PredictionRecord, threshold: float) -> PredictionRecord:
    """Re-derive predicted_domains and unresolved status at a confidence threshold."""
    passing = [c.domain for c in pred.candidates if c.confidence >= threshold]
    if not passing:
        return PredictionRecord(
            image_id=pred.image_id,
            candidates=pred.candidates,
            predicted_domains=[],
            unresolved=True,
            latency_ms=pred.latency_ms,
            cost_usd=pred.cost_usd,
        )
    return PredictionRecord(
        image_id=pred.image_id,
        candidates=pred.candidates,
        predicted_domains=passing,
        unresolved=False,
        latency_ms=pred.latency_ms,
        cost_usd=pred.cost_usd,
    )


def sweep_thresholds(
    manifest: DatasetManifest,
    prediction_set: PredictionSet,
    thresholds: list[float] | None = None,
    manual_accuracy: float | None = None,
) -> tuple[list[ThresholdPoint], float | None]:
    """Evaluate accuracy, coverage, and macro-F1 across confidence thresholds."""
    sweep_values = sorted(thresholds) if thresholds is not None else DEFAULT_THRESHOLDS
    aligned = [
        (r, p)
        for r, p in align_records_and_predictions(manifest, prediction_set)
        if not r.is_general_fallback
    ]
    total = len(aligned)
    if total == 0:
        return [], None

    points: list[ThresholdPoint] = []
    recommended: float | None = None

    for threshold in sweep_values:
        thresholded_pairs = [(r, apply_threshold(p, threshold)) for r, p in aligned]
        resolved_pairs = [(r, p) for r, p in thresholded_pairs if not p.unresolved]
        resolved_count = len(resolved_pairs)
        coverage = resolved_count / total
        unresolved_rate = 1.0 - coverage

        if resolved_count > 0:
            auto_correct = sum(
                1
                for r, p in resolved_pairs
                if p.predicted_domains == r.ground_truth_domains
            )
            auto_accuracy = auto_correct / resolved_count
        else:
            auto_accuracy = 0.0

        _, macro_f1, _ = compute_domain_metrics(thresholded_pairs)
        point = ThresholdPoint(
            threshold=threshold,
            auto_accuracy=round(auto_accuracy, 4),
            coverage=round(coverage, 4),
            macro_f1=macro_f1,
            unresolved_rate=round(unresolved_rate, 4),
        )
        points.append(point)

        if (
            recommended is None
            and coverage > 0.0
            and manual_accuracy is not None
            and auto_accuracy >= manual_accuracy
        ):
            recommended = threshold

    if recommended is None and points:
        best_f1_point = max(points, key=lambda pt: (pt.macro_f1, pt.coverage))
        if best_f1_point.coverage > 0.0:
            recommended = best_f1_point.threshold

    return points, recommended
