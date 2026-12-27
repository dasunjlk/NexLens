# Evaluation Report — `eval` split

## Strategy Comparison

| Strategy | Version | Exact Acc | Macro-F1 | Micro-F1 | ECE | Unresolved | p50 (ms) | p95 (ms) | Mean Cost ($) |
|---|---|---|---|---|---|---|---|---|---|
| `vision_classifier` | `vlm-gemini-3-flash-preview+3.1-flash-lite-preview` | 0.6600 | 0.8768 | 0.8467 | 0.0244 | 0.0000 | 3908.87 | 7207.27 | 0.000160 |
| `manual_baseline` | `manual-baseline-v1` | 1.0000 | 1.0000 | 1.0000 | 0.0000 | 0.0000 | 1500.00 | 1500.00 | 0.000000 |

## Summary

- **Best Macro-F1:** `manual_baseline`
- **Lowest p95 Latency:** `manual_baseline`
- **Lowest Mean Cost:** `manual_baseline`

## Strategy Details: `vision_classifier`

| Domain | Precision | Recall | F1 | Support |
|---|---|---|---|---|
| `text` | 0.5862 | 1.0000 | 0.7391 | 17 |
| `packaged_product` | 0.7333 | 1.0000 | 0.8462 | 11 |
| `prepared_food` | 0.7333 | 1.0000 | 0.8462 | 11 |
| `flora_fauna` | 0.9091 | 1.0000 | 0.9524 | 10 |
| `equation` | 1.0000 | 1.0000 | 1.0000 | 9 |

### Confusion Matrix

| GT \ Pred | `text` | `packaged_product` | `prepared_food` | `flora_fauna` | `equation` | `unresolved` |
|---|---|---|---|---|---|---|
| `text` | 8 | 1 | 0 | 0 | 0 | 0 |
| `packaged_product` | 0 | 11 | 0 | 0 | 0 | 0 |
| `prepared_food` | 2 | 0 | 9 | 0 | 0 | 0 |
| `flora_fauna` | 0 | 1 | 0 | 9 | 0 | 0 |
| `equation` | 0 | 0 | 0 | 0 | 9 | 0 |
| `unresolved` | 0 | 0 | 0 | 0 | 0 | 0 |

### Threshold Sweep

| Threshold | Auto Acc | Coverage | Macro-F1 | Unresolved |
|---|---|---|---|---|
| 0.10 | 0.4200 | 1.0000 | 0.7975 | 0.0000 |
| 0.20 | 0.5000 | 1.0000 | 0.8247 | 0.0000 |
| 0.30 | 0.5200 | 1.0000 | 0.8310 | 0.0000 |
| 0.40 | 0.5800 | 1.0000 | 0.8423 | 0.0000 |
| 0.50 | 0.6600 | 1.0000 | 0.8768 | 0.0000 |
| 0.60 | 0.6600 | 1.0000 | 0.8768 | 0.0000 |
| 0.70 | 0.7000 | 1.0000 | 0.8896 | 0.0000 |
| 0.80 | 0.7000 | 1.0000 | 0.9037 | 0.0000 |
| 0.90 | 0.8800 | 1.0000 | 0.9493 | 0.0000 |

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
