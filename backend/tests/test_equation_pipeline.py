import pytest

from app.schemas.contracts import ContextEnvelope, PipelineInput, RecognitionDomain
from app.services.equation_pipeline import EquationPipeline
from app.services.pipeline import PipelineRegistry


def test_equation_pipeline_solves_linear_equation_with_steps() -> None:
    pipeline = EquationPipeline()
    pipeline_input = PipelineInput(
        image_reference="eq_sample_1.png",
        context=ContextEnvelope(text_context="2*x + 4 = 10"),
    )

    result = pipeline.recognize(pipeline_input)

    assert result.unresolved is False
    assert result.domain is RecognitionDomain.EQUATION
    assert result.data_source is not None
    assert 0.0 <= result.confidence <= 1.0
    assert result.payload["parsed_expression"] == "2*x + 4 = 10"
    assert "x = 3" in result.payload["answer"]
    assert len(result.payload["steps"]) >= 3


def test_equation_pipeline_evaluates_expression_and_registers_in_registry() -> None:
    registry = PipelineRegistry()
    pipeline = EquationPipeline()
    registry.register(pipeline)

    pipeline_input = PipelineInput(
        image_reference="eq_sample_2.png",
        context=ContextEnvelope(text_context="2^3 + 1"),
    )
    result = registry.execute(
        RecognitionDomain.EQUATION,
        pipeline.metadata.pipeline_id,
        pipeline_input,
    )

    assert result.domain is RecognitionDomain.EQUATION
    assert result.payload["answer"] == "9"
    assert len(result.payload["steps"]) == 3


def test_equation_pipeline_solves_quadratic_and_uses_custom_parser() -> None:
    async def mock_parser(_: PipelineInput) -> tuple[str, float]:
        return "x**2 - 5*x + 6 = 0", 0.88

    pipeline = EquationPipeline(parser_fn=mock_parser)
    pipeline_input = PipelineInput(image_reference="quadratic_crop.png")

    result = pipeline.recognize(pipeline_input)

    assert result.unresolved is False
    assert result.domain is RecognitionDomain.EQUATION
    assert result.confidence == pytest.approx(0.88)
    assert result.payload["parsed_expression"] == "x**2 - 5*x + 6 = 0"
    assert "2" in result.payload["solutions"]
    assert "3" in result.payload["solutions"]


def test_equation_pipeline_returns_unresolved_when_missing_expression() -> None:
    pipeline = EquationPipeline()
    pipeline_input = PipelineInput(image_reference="blank_image.png")

    result = pipeline.recognize(pipeline_input)

    assert result.unresolved is True
    assert result.domain is None


def test_equation_pipeline_handles_malformed_expression_gracefully() -> None:
    pipeline = EquationPipeline()
    pipeline_input = PipelineInput(
        image_reference="bad_eq.png",
        context=ContextEnvelope(text_context="x = = 5"),
    )

    result = pipeline.recognize(pipeline_input)

    assert result.unresolved is False
    assert result.domain is RecognitionDomain.EQUATION
    assert result.payload["answer"] is None
    assert len(result.warnings) >= 1
