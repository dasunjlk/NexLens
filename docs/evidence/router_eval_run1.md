# Evaluation Report — `eval` split

## Strategy Comparison

| Strategy | Version | Exact Acc | Macro-F1 | Micro-F1 | ECE | Unresolved | p50 (ms) | p95 (ms) | Mean Cost ($) |
|---|---|---|---|---|---|---|---|---|---|
| `vision_classifier` | `vlm-gemini-3-flash-preview` | 0.2600 | 0.3937 | 0.4054 | 0.0171 | 0.7200 | 1996.46 | 7061.78 | 0.000039 |
| `manual_baseline` | `manual-baseline-v1` | 1.0000 | 1.0000 | 1.0000 | 0.0000 | 0.0000 | 1500.00 | 1500.00 | 0.000000 |

## Summary

- **Best Macro-F1:** `manual_baseline`
- **Lowest p95 Latency:** `manual_baseline`
- **Lowest Mean Cost:** `manual_baseline`

## Strategy Details: `vision_classifier`

| Domain | Precision | Recall | F1 | Support |
|---|---|---|---|---|
| `text` | 0.8000 | 0.2353 | 0.3636 | 17 |
| `packaged_product` | 0.0000 | 0.0000 | 0.0000 | 11 |
| `prepared_food` | 1.0000 | 0.3636 | 0.5333 | 11 |
| `flora_fauna` | 1.0000 | 0.4000 | 0.5714 | 10 |
| `equation` | 1.0000 | 0.3333 | 0.5000 | 9 |

### Confusion Matrix

| GT \ Pred | `text` | `packaged_product` | `prepared_food` | `flora_fauna` | `equation` | `unresolved` |
|---|---|---|---|---|---|---|
| `text` | 3 | 0 | 0 | 0 | 0 | 6 |
| `packaged_product` | 0 | 0 | 0 | 0 | 0 | 11 |
| `prepared_food` | 1 | 0 | 3 | 0 | 0 | 7 |
| `flora_fauna` | 0 | 0 | 0 | 4 | 0 | 6 |
| `equation` | 0 | 0 | 0 | 0 | 3 | 6 |
| `unresolved` | 0 | 0 | 0 | 0 | 0 | 0 |

### Threshold Sweep

| Threshold | Auto Acc | Coverage | Macro-F1 | Unresolved |
|---|---|---|---|---|
| 0.10 | 0.7143 | 0.2800 | 0.3800 | 0.7200 |
| 0.20 | 0.7857 | 0.2800 | 0.3876 | 0.7200 |
| 0.30 | 0.7857 | 0.2800 | 0.3876 | 0.7200 |
| 0.40 | 0.7857 | 0.2800 | 0.3876 | 0.7200 |
| 0.50 | 0.9286 | 0.2800 | 0.3937 | 0.7200 |
| 0.60 | 0.9286 | 0.2800 | 0.3937 | 0.7200 |
| 0.70 | 0.9286 | 0.2800 | 0.3937 | 0.7200 |
| 0.80 | 0.9286 | 0.2800 | 0.3937 | 0.7200 |
| 0.90 | 1.0000 | 0.2800 | 0.3971 | 0.7200 |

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
