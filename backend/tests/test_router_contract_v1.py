import json
import sys
from pathlib import Path

import pytest
from pydantic import ValidationError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.schemas.contracts import (
    PipelineInput,
    RecognitionDomain,
    RouterCandidate,
    RouterOutput,
    RouterStrategy,
)
from app.services.router import (
    BaseRouterStrategy,
    RouterStrategyMetadata,
    RouterStrategyRegistry,
)

FIXTURE_PATH = Path(__file__).resolve().parent / "fixtures" / "router_output_v1.json"


class StubRouterStrategy(BaseRouterStrategy):
    def __init__(self) -> None:
        self._metadata = RouterStrategyMetadata(
            strategy_id="stub-prefilter",
            strategy_type=RouterStrategy.DETERMINISTIC_PREFILTER,
            version="0.1",
            description="Deterministic stub for contract testing",
        )

    @property
    def metadata(self) -> RouterStrategyMetadata:
        return self._metadata

    def route(
        self,
        pipeline_input: PipelineInput,
        threshold: float | None = None,
    ) -> RouterOutput:
        return RouterOutput(
            strategy=self._metadata.strategy_type,
            candidates=[
                RouterCandidate(
                    domain=RecognitionDomain.TEXT,
                    confidence=0.85,
                    rationale="ocr_high_density",
                ),
                RouterCandidate(
                    domain=RecognitionDomain.EQUATION,
                    confidence=0.62,
                    rationale="math_symbols_present",
                ),
            ],
            threshold=0.5 if threshold is None else threshold,
            model_version=self._metadata.version,
            latency_ms=12.5,
        )


@pytest.mark.parametrize(
    "fixture_key",
    ["resolved_single", "resolved_multi_label", "unresolved_low_confidence"],
)
def test_router_output_v1_fixtures_round_trip(fixture_key: str) -> None:
    fixtures = json.loads(FIXTURE_PATH.read_text(encoding="utf-8"))
    output = RouterOutput.model_validate(fixtures[fixture_key])
    restored = RouterOutput.model_validate_json(output.model_dump_json())

    assert restored == output


def test_router_output_v1_populates_multi_label_selected_domains() -> None:
    output = RouterOutput(
        strategy=RouterStrategy.VISION_CLASSIFIER,
        threshold=0.6,
        candidates=[
            RouterCandidate(domain=RecognitionDomain.EQUATION, confidence=0.72),
            RouterCandidate(domain=RecognitionDomain.TEXT, confidence=0.91),
            RouterCandidate(domain=RecognitionDomain.PREPARED_FOOD, confidence=0.45),
        ],
    )

    assert output.unresolved is False
    assert output.selected_domains == [
        RecognitionDomain.TEXT,
        RecognitionDomain.EQUATION,
    ]


def test_router_output_v1_rejects_duplicate_domains() -> None:
    with pytest.raises(ValidationError, match="duplicate domain"):
        RouterOutput(
            candidates=[
                RouterCandidate(domain=RecognitionDomain.TEXT, confidence=0.8),
                RouterCandidate(domain=RecognitionDomain.TEXT, confidence=0.4),
            ]
        )


def test_router_output_v1_rejects_selected_domain_below_threshold() -> None:
    with pytest.raises(ValidationError, match="below threshold"):
        RouterOutput(
            threshold=0.7,
            candidates=[
                RouterCandidate(domain=RecognitionDomain.TEXT, confidence=0.9),
                RouterCandidate(domain=RecognitionDomain.EQUATION, confidence=0.3),
            ],
            selected_domains=[RecognitionDomain.EQUATION],
        )


def test_router_strategy_registry_registers_lists_and_routes() -> None:
    registry = RouterStrategyRegistry()
    strategy = StubRouterStrategy()
    registry.register(strategy)

    assert registry.get("stub-prefilter") is strategy
    assert (
        registry.list_strategies()[0].strategy_type
        is RouterStrategy.DETERMINISTIC_PREFILTER
    )

    output = registry.route_with(
        "stub-prefilter",
        PipelineInput(image_reference="captures/fixture.jpg"),
        threshold=0.6,
    )
    assert output.unresolved is False
    assert output.selected_domains == [
        RecognitionDomain.TEXT,
        RecognitionDomain.EQUATION,
    ]


def test_router_strategy_registry_rejects_duplicate_and_unknown_ids() -> None:
    registry = RouterStrategyRegistry()
    registry.register(StubRouterStrategy())

    with pytest.raises(ValueError, match="already registered"):
        registry.register(StubRouterStrategy())

    with pytest.raises(KeyError, match="unknown router strategy"):
        registry.get("missing")
