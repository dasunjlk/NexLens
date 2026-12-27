# Evaluation Report — `eval` split

## Strategy Comparison

| Strategy | Version | Exact Acc | Macro-F1 | Micro-F1 | ECE | Unresolved | p50 (ms) | p95 (ms) | Mean Cost ($) |
|---|---|---|---|---|---|---|---|---|---|
| `vision_classifier` | `vlm-gemini-3-flash-preview` | 0.3200 | 0.5845 | 0.5682 | 0.0181 | 0.5800 | 34609.68 | 65926.40 | 0.000062 |
| `manual_baseline` | `manual-baseline-v1` | 1.0000 | 1.0000 | 1.0000 | 0.0000 | 0.0000 | 1500.00 | 1500.00 | 0.000000 |

## Summary

- **Best Macro-F1:** `manual_baseline`
- **Lowest p95 Latency:** `manual_baseline`
- **Lowest Mean Cost:** `manual_baseline`

## Strategy Details: `vision_classifier`

| Domain | Precision | Recall | F1 | Support |
|---|---|---|---|---|
| `text` | 0.6667 | 0.3529 | 0.4615 | 17 |
| `packaged_product` | 0.8333 | 0.4545 | 0.5882 | 11 |
| `prepared_food` | 1.0000 | 0.4545 | 0.6250 | 11 |
| `flora_fauna` | 0.8000 | 0.4000 | 0.5333 | 10 |
| `equation` | 1.0000 | 0.5556 | 0.7143 | 9 |

### Confusion Matrix

| GT \ Pred | `text` | `packaged_product` | `prepared_food` | `flora_fauna` | `equation` | `unresolved` |
|---|---|---|---|---|---|---|
| `text` | 2 | 0 | 0 | 0 | 0 | 7 |
| `packaged_product` | 0 | 5 | 0 | 0 | 0 | 6 |
| `prepared_food` | 0 | 0 | 5 | 0 | 0 | 6 |
| `flora_fauna` | 0 | 0 | 0 | 4 | 0 | 6 |
| `equation` | 0 | 0 | 0 | 0 | 5 | 4 |
| `unresolved` | 0 | 0 | 0 | 0 | 0 | 0 |

### Threshold Sweep

| Threshold | Auto Acc | Coverage | Macro-F1 | Unresolved |
|---|---|---|---|---|
| 0.10 | 0.4286 | 0.4200 | 0.5457 | 0.5800 |
| 0.20 | 0.5238 | 0.4200 | 0.5583 | 0.5800 |
| 0.30 | 0.5238 | 0.4200 | 0.5583 | 0.5800 |
| 0.40 | 0.6667 | 0.4200 | 0.5705 | 0.5800 |
| 0.50 | 0.7619 | 0.4200 | 0.5845 | 0.5800 |
| 0.60 | 0.7619 | 0.4200 | 0.5845 | 0.5800 |
| 0.70 | 0.8095 | 0.4200 | 0.5921 | 0.5800 |
| 0.80 | 0.8095 | 0.4200 | 0.5921 | 0.5800 |
| 0.90 | 0.9524 | 0.4200 | 0.6071 | 0.5800 |

## Strategy Details: `manual_baseline`

| Domain | Precision | Recall | F1 | Support |
|---|---|---|---|---|
| `text` | 1.0000 | 1.0000 | 1.0000 | 17 |
| `packaged_product` | 1.0000 | 1.0000 | 1.0000 | 11 |
| `prepared_food` | 1.0000 | 1.0000 | 1.0000 | 11 |
| `flora_fauna` | 1.0000 | 1.0000 | 1.0000 | 10 |
| `equation` | 1.0000 | 1.0000 | 1.0000 | 9 |

### Confusion Matrix

| GT \ Pred | `text` | `packaged_product` | `prepared_food` | `flora_fauna` | `equation` | `unresolved` |
|---|---|---|---|---|---|---|
| `text` | 9 | 0 | 0 | 0 | 0 | 0 |
| `packaged_product` | 0 | 11 | 0 | 0 | 0 | 0 |
| `prepared_food` | 0 | 0 | 11 | 0 | 0 | 0 |
| `flora_fauna` | 0 | 0 | 0 | 10 | 0 | 0 |
| `equation` | 0 | 0 | 0 | 0 | 9 | 0 |
| `unresolved` | 0 | 0 | 0 | 0 | 0 | 0 |

### Threshold Sweep

| Threshold | Auto Acc | Coverage | Macro-F1 | Unresolved |
|---|---|---|---|---|
| 0.10 | 1.0000 | 1.0000 | 1.0000 | 0.0000 |
| 0.20 | 1.0000 | 1.0000 | 1.0000 | 0.0000 |
| 0.30 | 1.0000 | 1.0000 | 1.0000 | 0.0000 |
| 0.40 | 1.0000 | 1.0000 | 1.0000 | 0.0000 |
| 0.50 | 1.0000 | 1.0000 | 1.0000 | 0.0000 |
| 0.60 | 1.0000 | 1.0000 | 1.0000 | 0.0000 |
| 0.70 | 1.0000 | 1.0000 | 1.0000 | 0.0000 |
| 0.80 | 1.0000 | 1.0000 | 1.0000 | 0.0000 |
| 0.90 | 1.0000 | 1.0000 | 1.0000 | 0.0000 |
