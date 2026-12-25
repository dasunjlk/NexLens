# Evaluation Report — `eval` split

## Strategy Comparison

| Strategy | Version | Exact Acc | Macro-F1 | Micro-F1 | ECE | Unresolved | p50 (ms) | p95 (ms) | Mean Cost ($) |
|---|---|---|---|---|---|---|---|---|---|
| `vision_classifier` | `vlm-gemini-3-flash-preview` | 0.2800 | 0.4174 | 0.4054 | 0.0147 | 0.7000 | 32673.44 | 42726.65 | 0.000042 |
| `manual_baseline` | `manual-baseline-v1` | 1.0000 | 1.0000 | 1.0000 | 0.0000 | 0.0000 | 1500.00 | 1500.00 | 0.000000 |

## Summary

- **Best Macro-F1:** `manual_baseline`
- **Lowest p95 Latency:** `manual_baseline`
- **Lowest Mean Cost:** `manual_baseline`

## Strategy Details: `vision_classifier`

| Domain | Precision | Recall | F1 | Support |
|---|---|---|---|---|
| `text` | 0.6667 | 0.1176 | 0.2000 | 17 |
| `packaged_product` | 1.0000 | 0.0909 | 0.1667 | 11 |
| `prepared_food` | 1.0000 | 0.3636 | 0.5333 | 11 |
| `flora_fauna` | 1.0000 | 0.4000 | 0.5714 | 10 |
| `equation` | 1.0000 | 0.4444 | 0.6154 | 9 |

### Confusion Matrix

| GT \ Pred | `text` | `packaged_product` | `prepared_food` | `flora_fauna` | `equation` | `unresolved` |
|---|---|---|---|---|---|---|
| `text` | 2 | 0 | 0 | 0 | 0 | 7 |
| `packaged_product` | 0 | 1 | 0 | 0 | 0 | 10 |
| `prepared_food` | 0 | 0 | 4 | 0 | 0 | 7 |
| `flora_fauna` | 0 | 0 | 0 | 4 | 0 | 6 |
| `equation` | 0 | 0 | 0 | 0 | 4 | 5 |
| `unresolved` | 0 | 0 | 0 | 0 | 0 | 0 |

### Threshold Sweep

| Threshold | Auto Acc | Coverage | Macro-F1 | Unresolved |
|---|---|---|---|---|
| 0.10 | 0.6667 | 0.3000 | 0.4045 | 0.7000 |
| 0.20 | 0.6667 | 0.3000 | 0.4045 | 0.7000 |
| 0.30 | 0.6667 | 0.3000 | 0.4045 | 0.7000 |
| 0.40 | 0.7333 | 0.3000 | 0.4061 | 0.7000 |
| 0.50 | 0.9333 | 0.3000 | 0.4174 | 0.7000 |
| 0.60 | 0.9333 | 0.3000 | 0.4174 | 0.7000 |
| 0.70 | 0.9333 | 0.3000 | 0.4174 | 0.7000 |
| 0.80 | 0.9333 | 0.3000 | 0.4174 | 0.7000 |
| 0.90 | 1.0000 | 0.3000 | 0.4195 | 0.7000 |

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
