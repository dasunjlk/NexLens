"""CLI runner for T036 Router Baseline Evaluation Run 1 (SRS FR-113-116)."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
from time import perf_counter
from typing import Any
from urllib.parse import quote
from urllib.request import Request, urlopen

from evaluation.adapters import (
    ManualBaselineEvalStrategy,
    PrefilterEvalConfig,
    PrefilterSignalEvalStrategy,
    VlmClientEvalStrategy,
    VlmEvalConfig,
    VlmRawResult,
)
from evaluation.comparator import format_markdown_report
from evaluation.runner import run_evaluation
from evaluation.schemas import PredictionSet, ScoredCandidate
from labelling.schema import DatasetManifest, DomainLabel

_SYSTEM_INSTRUCTION = (
    "You are the NexLens domain classifier. Classify the input into one or more "
    "of the five supported domains: text, packaged_product, prepared_food, "
    "flora_fauna, equation. Return ranked candidates with calibrated confidence "
    "scores in [0.0, 1.0]. Never invent a sixth domain."
)

_VLM_RESPONSE_SCHEMA: dict[str, Any] = {
    "type": "OBJECT",
    "required": ["candidates"],
    "properties": {
        "candidates": {
            "type": "ARRAY",
            "items": {
                "type": "OBJECT",
                "required": ["domain", "confidence"],
                "properties": {
                    "domain": {
                        "type": "STRING",
                        "enum": [d.value for d in DomainLabel],
                    },
                    "confidence": {"type": "NUMBER"},
                    "label": {"type": "STRING", "nullable": True},
                    "rationale": {"type": "STRING", "nullable": True},
                },
            },
        }
    },
}


def load_api_key_from_env(env_path: Path = Path(".env")) -> str | None:
    """Read GEMINI_API_KEY from environment or a local .env file."""
    key = os.environ.get("GEMINI_API_KEY", "").strip()
    if key:
        return key
    if not env_path.is_file():
        return None
    for raw_line in env_path.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        name, val = line.split("=", 1)
        if name.strip() == "GEMINI_API_KEY":
            cleaned = val.strip().strip('"').strip("'")
            return cleaned or None
    return None


def make_gemini_rest_classifier(
    *,
    api_key: str,
    model: str = "gemini-2.5-flash",
    base_url: str = "https://generativelanguage.googleapis.com/v1beta",
    timeout_seconds: float = 20.0,
) -> Any:
    """Create a VlmClassifyFn calling Gemini generateContent over HTTPS."""
    url = f"{base_url.rstrip('/')}/models/{quote(model, safe='')}:generateContent"

    def _classify(image_base64: str, image_mime_type: str) -> VlmRawResult:
        payload = {
            "systemInstruction": {"parts": [{"text": _SYSTEM_INSTRUCTION}]},
            "contents": [
                {
                    "role": "user",
                    "parts": [
                        {
                            "text": (
                                "Classify the captured subject into the NexLens "
                                "recognition domains."
                            )
                        },
                        {
                            "inline_data": {
                                "mime_type": image_mime_type,
                                "data": image_base64,
                            }
                        },
                    ],
                }
            ],
            "generationConfig": {
                "temperature": 0.1,
                "maxOutputTokens": 512,
                "responseMimeType": "application/json",
                "responseSchema": _VLM_RESPONSE_SCHEMA,
            },
        }
        req = Request(
            url,
            data=json.dumps(payload).encode("utf-8"),
            headers={
                "Content-Type": "application/json",
                "x-goog-api-key": api_key,
            },
            method="POST",
        )
        start = perf_counter()
        with urlopen(req, timeout=timeout_seconds) as resp:
            body = json.loads(resp.read().decode("utf-8"))
        latency_ms = round((perf_counter() - start) * 1000.0, 3)

        text = body["candidates"][0]["content"]["parts"][0]["text"]
        parsed = json.loads(text)
        candidates = [
            ScoredCandidate(
                domain=DomainLabel(item["domain"]),
                confidence=float(item["confidence"]),
            )
            for item in parsed.get("candidates", [])
        ]
        usage = body.get("usageMetadata", {})
        return VlmRawResult(
            candidates=candidates,
            prompt_tokens=usage.get("promptTokenCount"),
            completion_tokens=usage.get("candidatesTokenCount"),
            latency_ms=latency_ms,
        )

    return _classify


def run_baseline(
    *,
    manifest_path: Path,
    repo_root: Path,
    output_path: Path,
    markdown_path: Path | None,
    save_predictions_dir: Path | None = None,
    vision_predictions_path: Path | None = None,
    prefilter_predictions_path: Path | None = None,
    manual_predictions_path: Path | None = None,
    prefilter_signals_path: Path | None = None,
    live_vlm: bool = False,
    include_manual_baseline: bool = False,
    gemini_model: str = "gemini-2.5-flash",
    api_key: str | None = None,
) -> int:
    """Execute configured strategies on manifest and write evaluation reports."""
    manifest = DatasetManifest.model_validate_json(
        manifest_path.read_text(encoding="utf-8")
    )
    labelable_records = [r for r in manifest.records if r.is_labelable]
    prediction_sets: list[PredictionSet] = []

    if vision_predictions_path is not None:
        prediction_sets.append(
            PredictionSet.model_validate_json(
                vision_predictions_path.read_text(encoding="utf-8")
            )
        )
    elif live_vlm:
        resolved_key = api_key or load_api_key_from_env(repo_root / ".env")
        if not resolved_key:
            raise ValueError("GEMINI_API_KEY is required when --live-vlm is enabled")
        vlm_strategy = VlmClientEvalStrategy(
            make_gemini_rest_classifier(api_key=resolved_key, model=gemini_model),
            repo_root=repo_root,
            config=VlmEvalConfig(model_version=f"vlm-{gemini_model}"),
        )
        prediction_sets.append(vlm_strategy.predict_batch(labelable_records))

    if prefilter_predictions_path is not None:
        prediction_sets.append(
            PredictionSet.model_validate_json(
                prefilter_predictions_path.read_text(encoding="utf-8")
            )
        )
    elif prefilter_signals_path is not None:
        signals = json.loads(prefilter_signals_path.read_text(encoding="utf-8"))
        pf_strategy = PrefilterSignalEvalStrategy(signals, config=PrefilterEvalConfig())
        prediction_sets.append(pf_strategy.predict_batch(labelable_records))

    if manual_predictions_path is not None:
        prediction_sets.append(
            PredictionSet.model_validate_json(
                manual_predictions_path.read_text(encoding="utf-8")
            )
        )
    elif include_manual_baseline:
        manual_strategy = ManualBaselineEvalStrategy()
        prediction_sets.append(manual_strategy.predict_batch(labelable_records))

    if not prediction_sets:
        raise ValueError("No strategy inputs provided for baseline evaluation")

    if save_predictions_dir is not None:
        save_predictions_dir.mkdir(parents=True, exist_ok=True)
        for pred_set in prediction_sets:
            out_file = save_predictions_dir / f"{pred_set.strategy.value}.json"
            out_file.write_text(pred_set.model_dump_json(indent=2), encoding="utf-8")

    comparison = run_evaluation(manifest, prediction_sets)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(comparison.model_dump_json(indent=2), encoding="utf-8")
    if markdown_path is not None:
        markdown_path.parent.mkdir(parents=True, exist_ok=True)
        markdown_path.write_text(format_markdown_report(comparison), encoding="utf-8")
    return 0


def main(argv: list[str] | None = None) -> int:
    """CLI entry point for T036 baseline evaluation."""
    parser = argparse.ArgumentParser(
        description="Run T036 router baseline evaluation and record evidence."
    )
    parser.add_argument(
        "--manifest",
        type=Path,
        default=Path("ml/datasets/eval_manifest.json"),
    )
    parser.add_argument("--repo-root", type=Path, default=Path("."))
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("docs/evidence/router_eval_run1.json"),
    )
    parser.add_argument(
        "--markdown",
        type=Path,
        default=Path("docs/evidence/router_eval_run1.md"),
    )
    parser.add_argument("--save-predictions-dir", type=Path, default=None)
    parser.add_argument("--vision-predictions", type=Path, default=None)
    parser.add_argument("--prefilter-predictions", type=Path, default=None)
    parser.add_argument("--manual-predictions", type=Path, default=None)
    parser.add_argument("--prefilter-signals", type=Path, default=None)
    parser.add_argument("--live-vlm", action="store_true")
    parser.add_argument("--include-manual-baseline", action="store_true")
    parser.add_argument("--gemini-model", default="gemini-2.5-flash")
    args = parser.parse_args(argv)

    return run_baseline(
        manifest_path=args.manifest,
        repo_root=args.repo_root,
        output_path=args.output,
        markdown_path=args.markdown,
        save_predictions_dir=args.save_predictions_dir,
        vision_predictions_path=args.vision_predictions,
        prefilter_predictions_path=args.prefilter_predictions,
        manual_predictions_path=args.manual_predictions,
        prefilter_signals_path=args.prefilter_signals,
        live_vlm=args.live_vlm,
        include_manual_baseline=args.include_manual_baseline,
        gemini_model=args.gemini_model,
    )


if __name__ == "__main__":
    raise SystemExit(main())
