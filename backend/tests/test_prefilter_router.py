import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.schemas.contracts import (
    ContextEnvelope,
    PipelineInput,
    RecognitionDomain,
    RouterStrategy,
)
from app.services.prefilter_router import (
    DeterministicPrefilterStrategy,
    PrefilterConfig,
    register_prefilter_strategy,
)
from app.services.router import RouterStrategyRegistry

FIXTURE_PATH = (
    Path(__file__).resolve().parent / "fixtures" / "prefilter_router_cases.json"
)


@pytest.mark.parametrize(
    "case_name",
    [
        "valid_barcode_ean13",
        "invalid_barcode_only",
        "printed_prose_text",
        "math_equation",
        "barcode_and_text_multilabel",
        "empty_signals_unresolved",
        "long_algebraic_equation",
        "subtraction_expression",
        "division_expression",
        "single_stray_char_block",
    ],
)
def test_prefilter_router_matches_shared_fixtures(case_name: str) -> None:
    cases = json.loads(FIXTURE_PATH.read_text(encoding="utf-8"))
    case = cases[case_name]

    strategy = DeterministicPrefilterStrategy(config=PrefilterConfig())
    pipeline_input = PipelineInput(
        image_reference="capture://frame_001.jpg",
        context=ContextEnvelope(
            metadata={
                "barcodes": case["barcodes"],
                "ocr": case["ocr"],
            }
        ),
    )

    output = strategy.route(pipeline_input)

    assert output.strategy == RouterStrategy.DETERMINISTIC_PREFILTER
    assert output.unresolved is case["expected_unresolved"]
    assert [d.value for d in output.selected_domains] == case[
        "expected_selected_domains"
    ]
    assert output.model_version == "prefilter-v1"
    assert output.latency_ms is not None and output.latency_ms >= 0.0


def test_prefilter_router_falls_back_to_text_context() -> None:
    strategy = DeterministicPrefilterStrategy(config=PrefilterConfig())
    pipeline_input = PipelineInput(
        image_reference="capture://frame_002.jpg",
        context=ContextEnvelope(text_context="Printed paragraph on a book page"),
    )

    output = strategy.route(pipeline_input)

    assert output.unresolved is False
    assert output.selected_domains == [RecognitionDomain.TEXT]


def test_prefilter_router_registers_and_routes_via_registry() -> None:
    registry = RouterStrategyRegistry()
    register_prefilter_strategy(
        registry,
        config=PrefilterConfig(model_version="prefilter-v1.1"),
    )

    pipeline_input = PipelineInput(
        image_reference="capture://frame_003.jpg",
        context=ContextEnvelope(
            metadata={"barcodes": [{"format": "ean13", "is_valid": True}]}
        ),
    )

    output = registry.route_with("deterministic_prefilter", pipeline_input)

    assert output.model_version == "prefilter-v1.1"
    assert output.selected_domains == [RecognitionDomain.PACKAGED_PRODUCT]
