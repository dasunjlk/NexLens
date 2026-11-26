"""CLI runner orchestrating NexLens evaluation across routing strategies (T009)."""

import argparse
from pathlib import Path

from labelling.schema import DatasetManifest

from evaluation.comparator import compare_strategies, format_markdown_report
from evaluation.metrics import evaluate_predictions
from evaluation.schemas import (
    EvaluationReport,
    PredictionSet,
    StrategyComparisonReport,
    StrategyName,
)
from evaluation.thresholds import sweep_thresholds


def run_evaluation(
    manifest: DatasetManifest,
    prediction_sets: list[PredictionSet],
    thresholds: list[float] | None = None,
) -> StrategyComparisonReport:
    """Evaluate one or more PredictionSets against a DatasetManifest."""
    if not prediction_sets:
        raise ValueError("At least one PredictionSet is required")

    preliminary_reports: list[tuple[PredictionSet, EvaluationReport]] = [
        (pred_set, evaluate_predictions(manifest, pred_set))
        for pred_set in prediction_sets
    ]

    manual_accuracy: float | None = None
    for pred_set, report in preliminary_reports:
        if pred_set.strategy == StrategyName.MANUAL_BASELINE:
            manual_accuracy = report.exact_match_accuracy
            break

    final_reports: list[EvaluationReport] = []
    for pred_set, report in preliminary_reports:
        sweep, recommended = sweep_thresholds(
            manifest,
            pred_set,
            thresholds=thresholds,
            manual_accuracy=manual_accuracy,
        )
        final_reports.append(
            report.model_copy(
                update={
                    "threshold_sweep": sweep,
                    "recommended_threshold": recommended,
                }
            )
        )

    return compare_strategies(manifest.split, final_reports)


def main(argv: list[str] | None = None) -> int:
    """CLI entry point for the offline evaluation harness."""
    parser = argparse.ArgumentParser(
        description="Evaluate NexLens domain routing strategies against a manifest."
    )
    parser.add_argument(
        "--manifest",
        required=True,
        type=Path,
        help="Path to canonical DatasetManifest JSON.",
    )
    parser.add_argument(
        "--predictions",
        required=True,
        nargs="+",
        type=Path,
        help="One or more PredictionSet JSON files.",
    )
    parser.add_argument(
        "--output",
        required=True,
        type=Path,
        help="Output path for StrategyComparisonReport JSON.",
    )
    parser.add_argument(
        "--markdown",
        type=Path,
        default=None,
        help="Optional output path for Markdown summary report.",
    )
    parser.add_argument(
        "--thresholds",
        nargs="+",
        type=float,
        default=None,
        help="Optional confidence thresholds for sweep (default: 0.1..0.9).",
    )
    args = parser.parse_args(argv)

    manifest = DatasetManifest.model_validate_json(
        args.manifest.read_text(encoding="utf-8")
    )
    prediction_sets = [
        PredictionSet.model_validate_json(path.read_text(encoding="utf-8"))
        for path in args.predictions
    ]

    comparison = run_evaluation(
        manifest,
        prediction_sets,
        thresholds=args.thresholds,
    )

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(comparison.model_dump_json(indent=2), encoding="utf-8")

    if args.markdown is not None:
        args.markdown.parent.mkdir(parents=True, exist_ok=True)
        args.markdown.write_text(format_markdown_report(comparison), encoding="utf-8")

    print(
        f"Evaluated {len(comparison.reports)} strategy(s) on '{comparison.manifest_split}' "
        f"split -> {args.output}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
