import sys
from pathlib import Path

import pytest
from pydantic import ValidationError

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.schemas.contracts import (
    ContextEnvelope,
    ImageCrop,
    PipelineInput,
    RecognitionDomain,
    SourceAttribution,
    UnifiedResult,
)
from app.services.pipeline import (
    BasePipeline,
    PipelineHealth,
    PipelineMetadata,
    PipelineRegistry,
)


def source_fixture() -> SourceAttribution:
    return SourceAttribution(source_name="Recorded fixture", source_type="fixture")


def result_fixture(
    domain: RecognitionDomain | None = RecognitionDomain.TEXT,
) -> UnifiedResult:
    return UnifiedResult(
        domain=domain,
        confidence=1.0,
        data_source=source_fixture() if domain is not None else None,
        unresolved=domain is None,
    )


class FixturePipeline(BasePipeline):
    def __init__(
        self,
        pipeline_id: str = "fixture",
        supported_domains: list[RecognitionDomain] | None = None,
        health_status: PipelineHealth = PipelineHealth.HEALTHY,
        result_domain: RecognitionDomain | None = None,
    ) -> None:
        self._metadata = PipelineMetadata(
            pipeline_id=pipeline_id,
            supported_domains=supported_domains or [RecognitionDomain.TEXT],
            version="1.0",
            capabilities=["fixture recognition"],
            health_status=health_status,
            health_message=(
                "Fixture service stopped"
                if health_status is PipelineHealth.UNAVAILABLE
                else None
            ),
        )
        self._result_domain = result_domain

    @property
    def metadata(self) -> PipelineMetadata:
        return self._metadata

    def recognize(self, pipeline_input: PipelineInput) -> UnifiedResult:
        assert pipeline_input.image_reference or pipeline_input.crops
        return result_fixture(
            self._result_domain or self._metadata.supported_domains[0]
        )


def test_pipeline_input_requires_an_image_or_crop() -> None:
    with pytest.raises(ValidationError, match="image or at least one crop"):
        PipelineInput()

    pipeline_input = PipelineInput(crops=[ImageCrop(reference="crop.jpg")])

    assert pipeline_input.crops[0].reference == "crop.jpg"


def test_unified_result_includes_calibrated_source_and_v1_fields() -> None:
    result = UnifiedResult(
        domain=RecognitionDomain.PACKAGED_PRODUCT,
        confidence=0.0,
        data_source=source_fixture(),
        tier_used="on_device",
        candidates=[{"label": "Candidate", "confidence": 0.4}],
        overlays=[{"text": "label", "x": 0.1}],
        actions=[{"type": "open_details"}],
    )
    restored = UnifiedResult.model_validate_json(result.model_dump_json())

    assert restored == result
    assert restored.data_source is not None
    assert restored.confidence == 0.0
    assert restored.tier_used == "on_device"


@pytest.mark.parametrize("confidence", [-0.01, 1.01])
def test_unified_result_rejects_uncalibrated_confidence(confidence: float) -> None:
    with pytest.raises(ValidationError):
        UnifiedResult(
            domain=RecognitionDomain.TEXT,
            confidence=confidence,
            data_source=source_fixture(),
        )


def test_resolved_result_requires_data_source() -> None:
    with pytest.raises(ValidationError, match="must include a data source"):
        UnifiedResult(domain=RecognitionDomain.TEXT, confidence=0.9)

    assert result_fixture(domain=None).unresolved is True


def test_registry_indexes_all_supported_domains_and_exposes_metadata() -> None:
    registry = PipelineRegistry()
    pipeline = FixturePipeline(
        supported_domains=[
            RecognitionDomain.TEXT,
            RecognitionDomain.EQUATION,
        ]
    )

    registry.register(pipeline)

    assert registry.get_by_domain(RecognitionDomain.TEXT, "fixture") is pipeline
    assert registry.get_by_domain(RecognitionDomain.EQUATION, "fixture") is pipeline
    assert registry.get_for_domain(RecognitionDomain.EQUATION) == [pipeline]
    assert registry.list_pipelines() == [pipeline.metadata]
    assert pipeline.metadata.capabilities == ["fixture recognition"]
    assert pipeline.metadata.health_status is PipelineHealth.HEALTHY


def test_registry_rejects_duplicate_domain_name_without_partial_registration() -> None:
    registry = PipelineRegistry()
    existing = FixturePipeline(
        supported_domains=[RecognitionDomain.TEXT, RecognitionDomain.EQUATION]
    )
    registry.register(existing)

    with pytest.raises(ValueError, match="already registered"):
        registry.register(
            FixturePipeline(
                pipeline_id="fixture",
                supported_domains=[
                    RecognitionDomain.EQUATION,
                    RecognitionDomain.PREPARED_FOOD,
                ],
            )
        )

    with pytest.raises(KeyError, match="unknown pipeline"):
        registry.get_by_domain(RecognitionDomain.PREPARED_FOOD, "fixture")


def test_registry_allows_same_name_for_different_domains() -> None:
    registry = PipelineRegistry()
    text_pipeline = FixturePipeline()
    equation_pipeline = FixturePipeline(supported_domains=[RecognitionDomain.EQUATION])
    registry.register(text_pipeline)
    registry.register(equation_pipeline)

    assert registry.get_by_domain(RecognitionDomain.TEXT, "fixture") is text_pipeline
    assert (
        registry.get_by_domain(RecognitionDomain.EQUATION, "fixture")
        is equation_pipeline
    )
    with pytest.raises(KeyError, match="ambiguous"):
        registry.get("fixture")


def test_registry_can_register_one_supported_domain_explicitly() -> None:
    registry = PipelineRegistry()
    pipeline = FixturePipeline(
        supported_domains=[
            RecognitionDomain.TEXT,
            RecognitionDomain.EQUATION,
        ]
    )
    registry.register(pipeline, domain=RecognitionDomain.TEXT)

    assert registry.get_for_domain(RecognitionDomain.TEXT) == [pipeline]
    assert registry.get_for_domain(RecognitionDomain.EQUATION) == []


def test_registry_rejects_unsupported_registration_domain() -> None:
    with pytest.raises(ValueError, match="does not support"):
        PipelineRegistry().register(
            FixturePipeline(),
            domain=RecognitionDomain.EQUATION,
        )


def test_registry_executes_pipeline_dynamically() -> None:
    registry = PipelineRegistry()
    pipeline = FixturePipeline()
    registry.register(pipeline)

    result = registry.execute(
        RecognitionDomain.TEXT,
        "fixture",
        PipelineInput(image_reference="fixture.jpg"),
    )

    assert result.domain is RecognitionDomain.TEXT
    assert result.confidence == 1.0


def test_registry_refuses_unavailable_pipeline() -> None:
    registry = PipelineRegistry()
    pipeline = FixturePipeline(health_status=PipelineHealth.UNAVAILABLE)
    registry.register(pipeline)

    with pytest.raises(RuntimeError, match="Fixture service stopped"):
        registry.execute(
            RecognitionDomain.TEXT,
            "fixture",
            PipelineInput(image_reference="fixture.jpg"),
        )


def test_registry_rejects_result_from_wrong_domain() -> None:
    registry = PipelineRegistry()
    registry.register(FixturePipeline(result_domain=RecognitionDomain.EQUATION))

    with pytest.raises(ValueError, match="returned equation"):
        registry.execute(
            RecognitionDomain.TEXT,
            "fixture",
            PipelineInput(image_reference="fixture.jpg"),
        )


def test_context_can_supply_the_image_reference() -> None:
    pipeline_input = PipelineInput(
        context=ContextEnvelope(scene_image_reference="scene.jpg")
    )

    assert pipeline_input.context.scene_image_reference == "scene.jpg"
