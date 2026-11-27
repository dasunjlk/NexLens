"""Multi-strategy comparison and Markdown report formatter (SRS FR-113-115)."""

from evaluation.schemas import EvaluationReport, StrategyComparisonReport


def compare_strategies(
    manifest_split: str,
    reports: list[EvaluationReport],
) -> StrategyComparisonReport:
    """Aggregate EvaluationReports across strategies and identify best performers."""
    if not reports:
        return StrategyComparisonReport(manifest_split=manifest_split, reports=[])

    best_f1 = max(reports, key=lambda r: r.macro_f1).strategy
    lowest_p95 = min(reports, key=lambda r: r.latency.p95_ms).strategy
    lowest_cost = min(reports, key=lambda r: r.cost.mean_usd).strategy

    return StrategyComparisonReport(
        manifest_split=manifest_split,
        reports=reports,
        best_macro_f1_strategy=best_f1,
        lowest_latency_p95_strategy=lowest_p95,
        lowest_cost_strategy=lowest_cost,
    )


def format_markdown_report(comparison: StrategyComparisonReport) -> str:
    """Render a StrategyComparisonReport as human-readable Markdown tables."""
    lines: list[str] = [
        f"# Evaluation Report — `{comparison.manifest_split}` split",
        "",
        "## Strategy Comparison",
        "",
        "| Strategy | Version | Exact Acc | Macro-F1 | Micro-F1 | ECE | Unresolved | p50 (ms) | p95 (ms) | Mean Cost ($) |",
        "|---|---|---|---|---|---|---|---|---|---|",
    ]
    for report in comparison.reports:
        lines.append(
            f"| `{report.strategy.value}` | `{report.model_version}` | "
            f"{report.exact_match_accuracy:.4f} | {report.macro_f1:.4f} | "
            f"{report.micro_f1:.4f} | {report.ece:.4f} | {report.unresolved_rate:.4f} | "
            f"{report.latency.p50_ms:.2f} | {report.latency.p95_ms:.2f} | "
            f"{report.cost.mean_usd:.6f} |"
        )

    lines.extend(["", "## Summary", ""])
    if comparison.best_macro_f1_strategy is not None:
        lines.append(
            f"- **Best Macro-F1:** `{comparison.best_macro_f1_strategy.value}`"
        )
    if comparison.lowest_latency_p95_strategy is not None:
        lines.append(
            f"- **Lowest p95 Latency:** `{comparison.lowest_latency_p95_strategy.value}`"
        )
    if comparison.lowest_cost_strategy is not None:
        lines.append(
            f"- **Lowest Mean Cost:** `{comparison.lowest_cost_strategy.value}`"
        )

    for report in comparison.reports:
        lines.extend(
            [
                "",
                f"## Strategy Details: `{report.strategy.value}`",
                "",
                "| Domain | Precision | Recall | F1 | Support |",
                "|---|---|---|---|---|",
            ]
        )
        for domain_key, metrics in report.per_domain.items():
            lines.append(
                f"| `{domain_key}` | {metrics.precision:.4f} | "
                f"{metrics.recall:.4f} | {metrics.f1:.4f} | {metrics.support} |"
            )

        cm = report.confusion_matrix
        header = "| GT \\ Pred | " + " | ".join(f"`{lbl}`" for lbl in cm.labels) + " |"
        sep = "|---|" + "|".join("---" for _ in cm.labels) + "|"
        lines.extend(["", "### Confusion Matrix", "", header, sep])
        for lbl, row in zip(cm.labels, cm.matrix, strict=True):
            lines.append(f"| `{lbl}` | " + " | ".join(str(v) for v in row) + " |")

        if report.threshold_sweep:
            lines.extend(
                [
                    "",
                    "### Threshold Sweep",
                    "",
                    "| Threshold | Auto Acc | Coverage | Macro-F1 | Unresolved |",
                    "|---|---|---|---|---|",
                ]
            )
            for pt in report.threshold_sweep:
                lines.append(
                    f"| {pt.threshold:.2f} | {pt.auto_accuracy:.4f} | "
                    f"{pt.coverage:.4f} | {pt.macro_f1:.4f} | {pt.unresolved_rate:.4f} |"
                )

    return "\n".join(lines) + "\n"
