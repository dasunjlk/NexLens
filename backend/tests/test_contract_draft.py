import json
import sys
from pathlib import Path

import pytest
from pydantic import ValidationError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.schemas.contracts import (
    ContextEnvelope,
    ConversationRequest,
    ConversationResponse,
    PipelineInput,
    RecognitionDomain,
    RouterCandidate,
    RouterOutput,
    SourceAttribution,
    UnifiedResult,
)
from app.services.pipeline import (
    BasePipeline,
    PipelineMetadata,
    PipelineRegistry,
)


class DummyPipeline(BasePipeline):
    def __init__(self) -> None:
        self._metadata = PipelineMetadata(
            pipeline_id="dummy-text",
            supported_domains=[RecognitionDomain.TEXT],
            version="0.1",
        )

    @property
    def metadata(self) -> PipelineMetadata:
        return self._metadata

    def recognize(self, pipeline_input: PipelineInput) -> UnifiedResult:
        return UnifiedResult(
            domain=RecognitionDomain.TEXT,
            entity="fixture-text",
            label="Fixture text",
            payload={"transcription": "Hello"},
            confidence=0.9,
            data_source=SourceAttribution(
                source_name="Recorded fixture",
                source_type="fixture",
            ),
        )


def resolved_result_fixture() -> dict[str, object]:
    return {
        "domain": "packaged_product",
        "entity": "3017620422003",
        "label": "Nutella",
        "payload": {"barcode": "3017620422003"},
        "confidence": 0.95,
        "data_source": {
            "source_name": "Open Food Facts",
            "source_type": "external_api",
            "reference": "https://world.openfoodfacts.org/",
        },
        "unresolved": False,
    }


def test_unified_result_json_round_trip() -> None:
    result = UnifiedResult.model_validate(resolved_result_fixture())
    restored = UnifiedResult.model_validate_json(result.model_dump_json())

    assert restored == result
    assert json.loads(result.model_dump_json())["confidence"] == 0.95


@pytest.mark.parametrize("confidence", [-0.01, 1.01])
def test_unified_result_rejects_confidence_out_of_range(confidence: float) -> None:
    fixture = resolved_result_fixture()
    fixture["confidence"] = confidence

    with pytest.raises(ValidationError):
        UnifiedResult.model_validate(fixture)


def test_unresolved_result_does_not_require_domain() -> None:
    result = UnifiedResult(
        confidence=0.2,
        unresolved=True,
        uncertainty=0.8,
        warnings=["Domain confidence is below the threshold"],
    )

    assert result.domain is None
    assert UnifiedResult.model_validate_json(result.model_dump_json()) == result


def test_resolved_result_requires_domain() -> None:
    with pytest.raises(ValidationError):
        UnifiedResult(confidence=0.9)


def test_router_output_sorts_candidates_and_resolves_above_threshold() -> None:
    router_output = RouterOutput(
        threshold=0.7,
        candidates=[
            RouterCandidate(domain=RecognitionDomain.EQUATION, confidence=0.75),
            RouterCandidate(domain=RecognitionDomain.TEXT, confidence=0.92),
        ],
    )

    assert router_output.unresolved is False
    assert router_output.candidates[0].domain is RecognitionDomain.TEXT


def test_router_output_returns_unresolved_below_threshold() -> None:
    router_output = RouterOutput(
        threshold=0.8,
        candidates=[
            RouterCandidate(
                domain=RecognitionDomain.PACKAGED_PRODUCT,
                confidence=0.6,
            ),
            RouterCandidate(domain=RecognitionDomain.TEXT, confidence=0.4),
        ],
    )

    assert router_output.unresolved is True
    assert router_output.general_description_fallback is True


def test_router_output_empty_candidates_are_unresolved() -> None:
    router_output = RouterOutput(threshold=0.5)

    assert router_output.unresolved is True


@pytest.mark.parametrize("confidence", [-0.01, 1.01])
def test_router_candidate_rejects_confidence_out_of_range(
    confidence: float,
) -> None:
    with pytest.raises(ValidationError):
        RouterCandidate(domain=RecognitionDomain.TEXT, confidence=confidence)


def test_context_and_pipeline_input_round_trip() -> None:
    pipeline_input = PipelineInput(
        image_reference="captures/fixture.jpg",
        context=ContextEnvelope(
            scene_image_reference="captures/fixture.jpg",
            text_context="printed title",
            quality_score=0.88,
            metadata={"interface": "I1"},
        ),
    )

    restored = PipelineInput.model_validate_json(pipeline_input.model_dump_json())

    assert restored == pipeline_input


def test_conversation_contract_round_trip() -> None:
    result = UnifiedResult.model_validate(resolved_result_fixture())
    request = ConversationRequest(
        stored_result=result,
        image_reference="captures/fixture.jpg",
        question="What is the barcode?",
    )
    response = ConversationResponse(
        answer="The barcode is 3017620422003.",
        grounded=True,
        confidence=0.9,
        uncertainty=0.1,
    )

    assert ConversationRequest.model_validate_json(request.model_dump_json()) == request
    assert (
        ConversationResponse.model_validate_json(response.model_dump_json()) == response
    )


def test_dummy_pipeline_conforms_to_base_interface() -> None:
    pipeline = DummyPipeline()
    pipeline_input = PipelineInput(image_reference="captures/fixture.jpg")

    result = pipeline.recognize(pipeline_input)

    assert isinstance(result, UnifiedResult)
    assert result.domain is RecognitionDomain.TEXT


def test_pipeline_registry_registers_and_lists_metadata() -> None:
    registry = PipelineRegistry()
    pipeline = DummyPipeline()

    registry.register(pipeline)

    assert registry.get("dummy-text") is pipeline
    assert registry.list_pipelines()[0].pipeline_id == "dummy-text"
