from types import SimpleNamespace

from app.schemas.contracts import PipelineInput, RecognitionDomain
from app.services.food_pipeline import FoodPipeline
from app.services.pipeline import PipelineRegistry


class _FakeGeminiClient:
    async def generate(self, req):
        return SimpleNamespace(
            parsed_json={
                "dish_name": "Chicken Rice",
                "confidence": 0.91,
                "ingredients": ["rice", "chicken"],
                "dietary_notes": ["contains poultry"],
                "warnings": [],
            },
            text="",
        )


def test_food_pipeline_metadata_and_registry_execution():
    registry = PipelineRegistry()
    pipeline = FoodPipeline(gemini_client=_FakeGeminiClient())
    registry.register(pipeline, domain=RecognitionDomain.PREPARED_FOOD)

    pipeline_input = PipelineInput(image_reference="fixture://food.jpg")
    result = registry.execute(
        RecognitionDomain.PREPARED_FOOD,
        pipeline.metadata.pipeline_id,
        pipeline_input,
    )

    assert result.domain == RecognitionDomain.PREPARED_FOOD
    assert result.entity == "Chicken Rice"
    assert result.unresolved is False
    assert result.payload["is_estimate_only"] is True


def test_food_pipeline_returns_unresolved_without_client():
    pipeline = FoodPipeline(gemini_client=None)
    result = pipeline.recognize(PipelineInput(image_reference="fixture://food.jpg"))

    assert result.unresolved is True
    assert result.domain is None
    assert result.warnings
