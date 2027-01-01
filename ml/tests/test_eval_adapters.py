"""Unit tests for ml.evaluation.adapters (T036)."""

import sys
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from evaluation.adapters import (
    EvalPricingConfig,
    ManualBaselineEvalStrategy,
    PrefilterEvalConfig,
    PrefilterSignalEvalStrategy,
    VlmClientEvalStrategy,
    VlmEvalConfig,
    VlmRawResult,
    build_prediction_record,
    calibrate_confidence,
)
from evaluation.schemas import ScoredCandidate, StrategyName
from labelling.schema import (
    AnnotatorSubmission,
    DatasetRecord,
    DomainLabel,
    ImageSourceType,
)


def _record(
    image_id: str,
    domains: list[DomainLabel],
    *,
    image_path: str = "raw/sample.jpg",
    is_general_fallback: bool = False,
) -> DatasetRecord:
    return DatasetRecord(
        image_id=image_id,
        image_path=image_path,
        image_source=ImageSourceType.TEAM_CAPTURE,
        source_detail="batch_1",
        licence="Team-Internal",
        consent_verified=True,
        annotator_1=AnnotatorSubmission(
            annotator_id="ann_1",
            domains=domains,
            is_general_fallback=is_general_fallback,
        ),
        ground_truth_domains=domains,
        is_general_fallback=is_general_fallback,
    )


def test_prefilter_signal_eval_strategy_covers_barcode_ocr_and_unresolved() -> None:
    signals: dict[str, dict[str, Any]] = {
        "img_prod": {
            "barcodes": [{"format": "ean13", "is_valid": True}],
            "ocr": {"text": "", "blocks": []},
            "latency_ms": 4.2,
        },
        "img_bad_bc": {
            "barcodes": [{"format": "code128", "is_valid": False}],
            "ocr": {"text": "", "blocks": []},
        },
        "img_text": {
            "barcodes": [],
            "ocr": {
                "text": "Printed paragraph on a book page.",
                "blocks": ["Printed paragraph on a book page."],
            },
        },
        "img_eq": {
            "barcodes": [],
            "ocr": {"text": "2x + 3 = 11", "blocks": ["2x + 3 = 11"]},
        },
        "img_empty": {"barcodes": [], "ocr": {"text": "", "blocks": []}},
    }
    strategy = PrefilterSignalEvalStrategy(signals, config=PrefilterEvalConfig())
    assert strategy.strategy_name == StrategyName.DETERMINISTIC_PREFILTER
    assert strategy.model_version == "prefilter-v1"

    prod = strategy.predict(_record("img_prod", [DomainLabel.PACKAGED_PRODUCT]))
    assert prod.unresolved is False
    assert prod.predicted_domains == [DomainLabel.PACKAGED_PRODUCT]
    assert prod.latency_ms == 4.2
    assert prod.cost_usd == 0.0

    bad_bc = strategy.predict(_record("img_bad_bc", [DomainLabel.PACKAGED_PRODUCT]))
    assert bad_bc.unresolved is True
    assert bad_bc.predicted_domains == []

    txt = strategy.predict(_record("img_text", [DomainLabel.TEXT]))
    assert txt.predicted_domains == [DomainLabel.TEXT]

    eq = strategy.predict(_record("img_eq", [DomainLabel.EQUATION]))
    assert eq.predicted_domains == [DomainLabel.EQUATION]

    empty = strategy.predict(_record("img_empty", [DomainLabel.PREPARED_FOOD]))
    assert empty.unresolved is True
    assert empty.candidates == []


def test_vlm_client_eval_strategy_calibrates_prices_and_handles_errors(
    tmp_path: Path,
) -> None:
    img_file = tmp_path / "b1_0001.jpg"
    img_file.write_bytes(b"\xff\xd8\xff\xe0test-jpeg")

    def fake_classify(image_base64: str, image_mime_type: str) -> VlmRawResult:
        assert image_base64
        assert image_mime_type == "image/jpeg"
        return VlmRawResult(
            candidates=[
                ScoredCandidate(domain=DomainLabel.PREPARED_FOOD, confidence=0.9),
                ScoredCandidate(domain=DomainLabel.TEXT, confidence=0.3),
            ],
            prompt_tokens=1000,
            completion_tokens=200,
            latency_ms=120.5,
        )

    config = VlmEvalConfig(
        threshold=0.5,
        calibration_temperature=1.0,
        pricing=EvalPricingConfig(
            input_cost_per_1m_usd=0.10, output_cost_per_1m_usd=0.40
        ),
    )
    strategy = VlmClientEvalStrategy(fake_classify, repo_root=tmp_path, config=config)
    assert strategy.strategy_name == StrategyName.VISION_CLASSIFIER
    assert strategy.model_version == "vlm-gemini-v1"

    pred = strategy.predict(
        _record("b1_0001", [DomainLabel.PREPARED_FOOD], image_path="b1_0001.jpg")
    )
    assert pred.unresolved is False
    assert pred.predicted_domains == [DomainLabel.PREPARED_FOOD]
    assert pred.latency_ms == 120.5
    assert pred.cost_usd == 0.00018

    def failing_classify(image_base64: str, image_mime_type: str) -> VlmRawResult:
        raise RuntimeError("upstream 503")

    failing_strategy = VlmClientEvalStrategy(
        failing_classify, repo_root=tmp_path, config=config
    )
    fail_pred = failing_strategy.predict(
        _record("b1_0001", [DomainLabel.PREPARED_FOOD], image_path="b1_0001.jpg")
    )
    assert fail_pred.unresolved is True
    assert fail_pred.candidates == []
    assert fail_pred.cost_usd == 0.0
    assert len(failing_strategy.errors) == 1
    assert failing_strategy.errors[0][0] == "b1_0001"
    assert "RuntimeError" in failing_strategy.errors[0][1]


def test_manual_baseline_and_helpers() -> None:
    assert calibrate_confidence(0.8, 1.0) == 0.8
    assert 0.5 < calibrate_confidence(0.9, 2.0) < 0.9

    deduped = build_prediction_record(
        image_id="img_dup",
        candidates=[
            ScoredCandidate(domain=DomainLabel.TEXT, confidence=0.4),
            ScoredCandidate(domain=DomainLabel.TEXT, confidence=0.85),
        ],
        threshold=0.5,
        latency_ms=10.0,
    )
    assert deduped.predicted_domains == [DomainLabel.TEXT]
    assert deduped.candidates[0].confidence == 0.85

    manual = ManualBaselineEvalStrategy(default_latency_ms=1200.0)
    assert manual.strategy_name == StrategyName.MANUAL_BASELINE
    p_ok = manual.predict(_record("m1", [DomainLabel.FLORA_FAUNA]))
    assert p_ok.predicted_domains == [DomainLabel.FLORA_FAUNA]
    assert p_ok.latency_ms == 1200.0

    p_fb = manual.predict(_record("m2", [], is_general_fallback=True))
    assert p_fb.unresolved is True
