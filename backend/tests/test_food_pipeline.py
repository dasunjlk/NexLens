import base64
from types import SimpleNamespace

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.main import create_app
from app.routers import recognize as recognize_module
from app.schemas.contracts import (
    PipelineInput,
    RecognitionDomain,
    RouterCandidate,
    RouterOutput,
    RouterStrategy,
)
from app.services import auth as auth_module
from app.services.food_pipeline import FoodPipeline
from app.services.gemini_client import GeminiClientError
from app.services.pipeline import PipelineRegistry
from app.services.router import BaseRouterStrategy, RouterStrategyMetadata


class _FakeGeminiClient:
    def __init__(self, response=None, error: Exception | None = None) -> None:
        self._response = response
        self._error = error
        self.last_req = None

    async def generate(self, req):
        self.last_req = req
        if self._error is not None:
            raise self._error
        if self._response is not None:
            return self._response
        return SimpleNamespace(
            parsed_json={
                "dish_name": "Chicken Rice",
                "confidence": 0.91,
                "ingredients": ["rice", "chicken"],
                "dietary_notes": ["contains poultry"],
                "recipe": "Simmer spiced rice and serve with poached chicken.",
                "warnings": [],
            },
            text="",
        )


class _StubFoodRouter(BaseRouterStrategy):
    def __init__(self) -> None:
        self._meta = RouterStrategyMetadata(
            strategy_id="stub_food_router",
            strategy_type=RouterStrategy.DETERMINISTIC_PREFILTER,
            version="1.0.0",
        )

    @property
    def metadata(self) -> RouterStrategyMetadata:
        return self._meta

    def route(
        self,
        pipeline_input: PipelineInput,
        threshold: float | None = None,
    ) -> RouterOutput:
        del pipeline_input
        return RouterOutput(
            strategy=RouterStrategy.DETERMINISTIC_PREFILTER,
            candidates=[
                RouterCandidate(
                    domain=RecognitionDomain.PREPARED_FOOD,
                    confidence=0.92,
                    rationale="food_fixture",
                )
            ],
            threshold=0.5 if threshold is None else threshold,
        )


def test_food_pipeline_metadata_and_registry_execution():
    registry = PipelineRegistry()
    client = _FakeGeminiClient()
    pipeline = FoodPipeline(gemini_client=client)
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
    assert (
        result.payload["recipe"] == "Simmer spiced rice and serve with poached chicken."
    )


def test_food_pipeline_returns_unresolved_without_client():
    pipeline = FoodPipeline(gemini_client=None)
    result = pipeline.recognize(PipelineInput(image_reference="fixture://food.jpg"))

    assert result.unresolved is True
    assert result.domain is None
    assert result.warnings


def test_food_pipeline_handles_gemini_client_error():
    err = GeminiClientError("upstream unavailable")
    pipeline = FoodPipeline(gemini_client=_FakeGeminiClient(error=err))
    result = pipeline.recognize(PipelineInput(image_reference="fixture://food.jpg"))

    assert result.unresolved is True
    assert any("Gemini food lookup failed" in w for w in result.warnings)


def test_food_pipeline_handles_malformed_json_and_empty_dish_name():
    bad_json_client = _FakeGeminiClient(
        response=SimpleNamespace(parsed_json=None, text="{not-json")
    )
    res_bad = FoodPipeline(gemini_client=bad_json_client).recognize(
        PipelineInput(image_reference="fixture://food.jpg")
    )
    assert res_bad.unresolved is True

    empty_dish_client = _FakeGeminiClient(
        response=SimpleNamespace(
            parsed_json={"dish_name": "   ", "confidence": 0.8},
            text="",
        )
    )
    res_empty = FoodPipeline(gemini_client=empty_dish_client).recognize(
        PipelineInput(image_reference="fixture://food.jpg")
    )
    assert res_empty.unresolved is True


def test_food_pipeline_missing_image_invalid_base64_and_data_uri_mimes():
    pipeline = FoodPipeline(gemini_client=_FakeGeminiClient())

    missing = pipeline.recognize(
        PipelineInput.model_construct(image_reference=None, crops=[])
    )
    assert missing.unresolved is True

    invalid_b64_client = _FakeGeminiClient()
    invalid_b64 = FoodPipeline(gemini_client=invalid_b64_client).recognize(
        PipelineInput(image_reference="not-valid-base64!!!")
    )
    assert invalid_b64.unresolved is False
    assert invalid_b64_client.last_req is not None
    assert invalid_b64_client.last_req.image_base64 is None

    raw_bytes = b"fake-image-bytes"
    b64_payload = base64.b64encode(raw_bytes).decode("ascii")

    for mime in ("image/png", "image/webp"):
        client = _FakeGeminiClient()
        res = FoodPipeline(gemini_client=client).recognize(
            PipelineInput(image_reference=f"data:{mime};base64,{b64_payload}")
        )
        assert res.unresolved is False
        assert client.last_req is not None
        assert client.last_req.image_mime_type == mime
        assert client.last_req.image_base64 == b64_payload


def test_food_pipeline_clamps_confidence_and_non_numeric_fallback():
    high_client = _FakeGeminiClient(
        response=SimpleNamespace(
            parsed_json={"dish_name": "Curry", "confidence": 4.5, "recipe": "Simmer."},
            text="",
        )
    )
    high_res = FoodPipeline(gemini_client=high_client).recognize(
        PipelineInput(image_reference="fixture://food.jpg")
    )
    assert high_res.confidence == 1.0

    low_client = _FakeGeminiClient(
        response=SimpleNamespace(
            parsed_json={"dish_name": "Curry", "confidence": -2.0},
            text="",
        )
    )
    low_res = FoodPipeline(gemini_client=low_client).recognize(
        PipelineInput(image_reference="fixture://food.jpg")
    )
    assert low_res.confidence == 0.0

    nan_client = _FakeGeminiClient(
        response=SimpleNamespace(
            parsed_json={"dish_name": "Curry", "confidence": "invalid"},
            text="",
        )
    )
    nan_res = FoodPipeline(gemini_client=nan_client).recognize(
        PipelineInput(image_reference="fixture://food.jpg")
    )
    assert nan_res.confidence == 0.5


def test_recognize_endpoint_dispatches_prepared_food():
    class DummyUser:
        user_id = "user-123"

    async def fake_auth(settings=None, authorization=None):
        del settings, authorization
        return DummyUser()

    app: FastAPI = create_app()
    app.dependency_overrides[recognize_module.require_authenticated_user] = fake_auth
    app.dependency_overrides[auth_module.require_authenticated_user] = fake_auth

    registry = PipelineRegistry()
    registry.register(
        FoodPipeline(gemini_client=_FakeGeminiClient()),
        domain=RecognitionDomain.PREPARED_FOOD,
    )
    app.state.pipeline_registry = registry
    app.state.router_registry.register(_StubFoodRouter())

    client = TestClient(app)
    resp = client.post(
        "/v1/recognize",
        json={
            "input": {"image_reference": "fixture://food.jpg"},
            "strategy_id": "stub_food_router",
            "threshold": 0.5,
        },
        headers={"Authorization": "Bearer test-token"},
    )
    assert resp.status_code == 200
    body = resp.json()
    assert body["action"] == "auto_dispatch"
    assert "prepared_food" in body["results"]
    assert body["results"]["prepared_food"]["payload"]["recipe"] == (
        "Simmer spiced rice and serve with poached chicken."
    )
