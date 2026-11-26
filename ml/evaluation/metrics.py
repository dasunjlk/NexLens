"""Pure-Python evaluation metrics for NexLens domain routing (SRS FR-113-115)."""

import math

from labelling.schema import DatasetManifest, DatasetRecord, DomainLabel

from evaluation.schemas import (
    ConfusionMatrix,
    CostStats,
    DomainMetrics,
    EvaluationReport,
    LatencyStats,
    PredictionRecord,
    PredictionSet,
)

UNRESOLVED_LABEL = "unresolved"


def _safe_div(numerator: float, denominator: float) -> float:
    """Return numerator / denominator, or 0.0 when denominator is zero."""
    return numerator / denominator if denominator > 0.0 else 0.0


def _percentile(sorted_values: list[float], pct: float) -> float:
    """Compute linear-interpolated percentile in [0, 100] on sorted values."""
    if not sorted_values:
        return 0.0
    if len(sorted_values) == 1:
        return sorted_values[0]
    rank = (pct / 100.0) * (len(sorted_values) - 1)
    low = math.floor(rank)
    high = math.ceil(rank)
    if low == high:
        return sorted_values[low]
    weight = rank - low
    return sorted_values[low] * (1.0 - weight) + sorted_values[high] * weight


def align_records_and_predictions(
    manifest: DatasetManifest,
    prediction_set: PredictionSet,
) -> list[tuple[DatasetRecord, PredictionRecord]]:
    """Pair each labelable manifest record with its prediction by image_id."""
    by_id = {pred.image_id: pred for pred in prediction_set.predictions}
    pairs: list[tuple[DatasetRecord, PredictionRecord]] = []
    for record in manifest.records:
        if not record.is_labelable:
            continue
        if record.image_id not in by_id:
            raise ValueError(
                f"Missing prediction for labelable image_id '{record.image_id}'"
            )
        pairs.append((record, by_id[record.image_id]))
    return pairs


def compute_domain_metrics(
    pairs: list[tuple[DatasetRecord, PredictionRecord]],
) -> tuple[dict[str, DomainMetrics], float, float]:
    """Compute per-domain precision/recall/F1 plus macro-F1 and micro-F1."""
    per_domain: dict[str, DomainMetrics] = {}
    total_tp = 0
    total_fp = 0
    total_fn = 0
    f1_values: list[float] = []

    for domain in DomainLabel:
        tp = fp = fn = tn = 0
        for record, pred in pairs:
            gt_has = domain in record.ground_truth_domains
            pred_has = (not pred.unresolved) and (domain in pred.predicted_domains)
            if gt_has and pred_has:
                tp += 1
            elif not gt_has and pred_has:
                fp += 1
            elif gt_has and not pred_has:
                fn += 1
            else:
                tn += 1

        precision = _safe_div(tp, tp + fp)
        recall = _safe_div(tp, tp + fn)
        f1 = _safe_div(2.0 * precision * recall, precision + recall)
        support = tp + fn

        per_domain[domain.value] = DomainMetrics(
            domain=domain,
            tp=tp,
            fp=fp,
            fn=fn,
            tn=tn,
            precision=round(precision, 4),
            recall=round(recall, 4),
            f1=round(f1, 4),
            support=support,
        )
        total_tp += tp
        total_fp += fp
        total_fn += fn
        if support > 0:
            f1_values.append(f1)

    macro_f1 = _safe_div(sum(f1_values), len(f1_values))
    micro_p = _safe_div(total_tp, total_tp + total_fp)
    micro_r = _safe_div(total_tp, total_tp + total_fn)
    micro_f1 = _safe_div(2.0 * micro_p * micro_r, micro_p + micro_r)
    return per_domain, round(macro_f1, 4), round(micro_f1, 4)


def compute_confusion_matrix(
    pairs: list[tuple[DatasetRecord, PredictionRecord]],
) -> ConfusionMatrix:
    """Build a 6x6 confusion matrix over the 5 domains plus 'unresolved'."""
    labels = [domain.value for domain in DomainLabel] + [UNRESOLVED_LABEL]
    index_by_label = {label: idx for idx, label in enumerate(labels)}
    matrix = [[0 for _ in labels] for _ in labels]

    for record, pred in pairs:
        gt_label = (
            record.ground_truth_domains[0].value
            if record.ground_truth_domains
            else UNRESOLVED_LABEL
        )
        if pred.unresolved or not pred.predicted_domains:
            pred_label = UNRESOLVED_LABEL
        elif pred.candidates:
            pred_label = pred.candidates[0].domain.value
        else:
            pred_label = pred.predicted_domains[0].value

        matrix[index_by_label[gt_label]][index_by_label[pred_label]] += 1

    return ConfusionMatrix(labels=labels, matrix=matrix)


def compute_ece(
    pairs: list[tuple[DatasetRecord, PredictionRecord]],
    num_bins: int = 10,
) -> float:
    """Compute Expected Calibration Error (ECE) on top-1 candidate confidence."""
    scored: list[tuple[float, float]] = []
    for record, pred in pairs:
        if not pred.candidates:
            continue
        top = pred.candidates[0]
        is_correct = (
            1.0
            if (not pred.unresolved and top.domain in record.ground_truth_domains)
            else 0.0
        )
        scored.append((top.confidence, is_correct))

    if not scored:
        return 0.0

    bins: list[list[tuple[float, float]]] = [[] for _ in range(num_bins)]
    for conf, acc in scored:
        bin_idx = min(int(conf * num_bins), num_bins - 1)
        bins[bin_idx].append((conf, acc))

    n = len(scored)
    ece = 0.0
    for bucket in bins:
        if not bucket:
            continue
        avg_conf = sum(c for c, _ in bucket) / len(bucket)
        avg_acc = sum(a for _, a in bucket) / len(bucket)
        ece += (len(bucket) / n) * abs(avg_acc - avg_conf)
    return round(ece, 4)


def compute_latency_stats(predictions: list[PredictionRecord]) -> LatencyStats:
    """Compute mean, p50, p95, min, and max latency in milliseconds."""
    if not predictions:
        return LatencyStats(mean_ms=0.0, p50_ms=0.0, p95_ms=0.0, min_ms=0.0, max_ms=0.0)
    values = sorted(p.latency_ms for p in predictions)
    return LatencyStats(
        mean_ms=round(sum(values) / len(values), 3),
        p50_ms=round(_percentile(values, 50.0), 3),
        p95_ms=round(_percentile(values, 95.0), 3),
        min_ms=round(values[0], 3),
        max_ms=round(values[-1], 3),
    )


def compute_cost_stats(predictions: list[PredictionRecord]) -> CostStats:
    """Compute total and mean per-request cost in USD."""
    if not predictions:
        return CostStats(total_usd=0.0, mean_usd=0.0)
    total = sum(p.cost_usd for p in predictions)
    return CostStats(
        total_usd=round(total, 6),
        mean_usd=round(total / len(predictions), 6),
    )


def evaluate_predictions(
    manifest: DatasetManifest,
    prediction_set: PredictionSet,
) -> EvaluationReport:
    """Compute the full EvaluationReport for a manifest and PredictionSet."""
    excluded_unlabelable = sum(1 for r in manifest.records if not r.is_labelable)
    aligned = align_records_and_predictions(manifest, prediction_set)

    domain_pairs = [(r, p) for r, p in aligned if not r.is_general_fallback]
    fallback_pairs = [(r, p) for r, p in aligned if r.is_general_fallback]
    handwritten_pairs = [(r, p) for r, p in aligned if r.is_handwritten_negative]

    exact_matches = sum(
        1
        for r, p in domain_pairs
        if (not p.unresolved) and (p.predicted_domains == r.ground_truth_domains)
    )
    exact_match_accuracy = _safe_div(exact_matches, len(domain_pairs))
    unresolved_count = sum(1 for _, p in domain_pairs if p.unresolved)
    unresolved_rate = _safe_div(unresolved_count, len(domain_pairs))

    per_domain, macro_f1, micro_f1 = compute_domain_metrics(domain_pairs)
    confusion = compute_confusion_matrix(domain_pairs)
    ece = compute_ece(domain_pairs)

    fallback_accuracy: float | None = None
    if fallback_pairs:
        fb_ok = sum(
            1 for _, p in fallback_pairs if p.unresolved or not p.predicted_domains
        )
        fallback_accuracy = round(_safe_div(fb_ok, len(fallback_pairs)), 4)

    hw_rejection_rate: float | None = None
    if handwritten_pairs:
        hw_ok = sum(
            1 for _, p in handwritten_pairs if p.unresolved or not p.predicted_domains
        )
        hw_rejection_rate = round(_safe_div(hw_ok, len(handwritten_pairs)), 4)

    all_preds = [p for _, p in aligned]
    return EvaluationReport(
        strategy=prediction_set.strategy,
        model_version=prediction_set.model_version,
        total_records=len(manifest.records),
        labelable_domain_records=len(domain_pairs),
        excluded_unlabelable=excluded_unlabelable,
        general_fallback_records=len(fallback_pairs),
        handwritten_negative_records=len(handwritten_pairs),
        exact_match_accuracy=round(exact_match_accuracy, 4),
        macro_f1=macro_f1,
        micro_f1=micro_f1,
        ece=ece,
        unresolved_rate=round(unresolved_rate, 4),
        fallback_accuracy=fallback_accuracy,
        handwritten_negative_rejection_rate=hw_rejection_rate,
        per_domain=per_domain,
        confusion_matrix=confusion,
        latency=compute_latency_stats(all_preds),
        cost=compute_cost_stats(all_preds),
    )
