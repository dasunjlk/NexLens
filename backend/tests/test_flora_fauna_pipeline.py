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
from app.services.flora_fauna_pipeline import FloraFaunaPipeline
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
                "common_name": "Asian Elephant",
                "scientific_name": "Elephas maximus",
                "category": "fauna",
                "confidence": 0.94,
                "habitat": "Forests and grasslands",
                "conservation_notes": ["Endangered"],
                "safety_notes": ["Maintain a safe distance."],
                "warnings": [],
            },
            text="",
        )


class _StubFloraFaunaRouter(BaseRouterStrategy):
    def __init__(self) -> None:
        self._meta = RouterStrategyMetadata(
            strategy_id="stub_flora_fauna_router",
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
                    domain=RecognitionDomain.FLORA_FAUNA,
                    confidence=0.92,
                    rationale="flora_fauna_fixture",
                )
            ],
            threshold=0.5 if threshold is None else threshold,
        )


def test_flora_fauna_pipeline_metadata_and_registry_execution():
    registry = PipelineRegistry()
    client = _FakeGeminiClient()
    pipeline = FloraFaunaPipeline(gemini_client=client)
    registry.register(pipeline, domain=RecognitionDomain.FLORA_FAUNA)

    result = registry.execute(
        RecognitionDomain.FLORA_FAUNA,
        pipeline.metadata.pipeline_id,
        PipelineInput(image_reference="fixture://elephant.jpg"),
    )

    assert result.domain == RecognitionDomain.FLORA_FAUNA
    assert result.entity == "Asian Elephant"
    assert result.label == "Asian Elephant (Elephas maximus)"
    assert result.unresolved is False
    assert result.payload["category"] == "fauna"
    assert result.payload["is_estimate_only"] is True


def test_flora_fauna_pipeline_returns_unresolved_without_client():
    pipeline = FloraFaunaPipeline(gemini_client=None)
    result = pipeline.recognize(PipelineInput(image_reference="fixture://plant.jpg"))

    assert result.unresolved is True
    assert result.domain is None
    assert result.warnings


def test_flora_fauna_pipeline_handles_gemini_client_error():
    err = GeminiClientError("upstream unavailable")
    pipeline = FloraFaunaPipeline(gemini_client=_FakeGeminiClient(error=err))
    result = pipeline.recognize(PipelineInput(image_reference="fixture://plant.jpg"))

    assert result.unresolved is True
    assert any("Gemini flora/fauna lookup failed" in w for w in result.warnings)


def test_flora_fauna_pipeline_handles_malformed_json_and_empty_name():
    bad_json_client = _FakeGeminiClient(
        response=SimpleNamespace(parsed_json=None, text="{not-json")
    )
    res_bad = FloraFaunaPipeline(gemini_client=bad_json_client).recognize(
        PipelineInput(image_reference="fixture://plant.jpg")
    )
    assert res_bad.unresolved is True

    empty_name_client = _FakeGeminiClient(
        response=SimpleNamespace(
            parsed_json={"common_name": "   ", "confidence": 0.8},
            text="",
        )
    )
    res_empty = FloraFaunaPipeline(gemini_client=empty_name_client).recognize(
        PipelineInput(image_reference="fixture://plant.jpg")
    )
    assert res_empty.unresolved is True


def test_flora_fauna_pipeline_missing_image_invalid_base64_and_mimes():
    pipeline = FloraFaunaPipeline(gemini_client=_FakeGeminiClient())

    missing = pipeline.recognize(
        PipelineInput.model_construct(image_reference=None, crops=[])
    )
    assert missing.unresolved is True

    invalid_b64_client = _FakeGeminiClient()
    invalid_b64 = FloraFaunaPipeline(gemini_client=invalid_b64_client).recognize(
        PipelineInput(image_reference="not-valid-base64!!!")
    )
    assert invalid_b64.unresolved is False
    assert invalid_b64_client.last_req is not None
    assert invalid_b64_client.last_req.image_base64 is None

    raw_bytes = b"fake-image-bytes"
    b64_payload = base64.b64encode(raw_bytes).decode("ascii")

    for mime in ("image/png", "image/webp"):
        client = _FakeGeminiClient()
        res = FloraFaunaPipeline(gemini_client=client).recognize(
            PipelineInput(image_reference=f"data:{mime};base64,{b64_payload}")
        )
        assert res.unresolved is False
        assert client.last_req is not None
        assert client.last_req.image_mime_type == mime
        assert client.last_req.image_base64 == b64_payload


def test_flora_fauna_pipeline_clamps_confidence_and_normalizes_category():
    client = _FakeGeminiClient(
        response=SimpleNamespace(
            parsed_json={
                "common_name": "Lotus",
                "category": "plant",
                "confidence": 2.5,
            },
            text="",
        )
    )
    res = FloraFaunaPipeline(gemini_client=client).recognize(
        PipelineInput(image_reference="fixture://lotus.jpg")
    )
    assert res.confidence == 1.0
    assert res.payload["category"] == "unknown"


def test_recognize_endpoint_dispatches_flora_fauna():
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
        FloraFaunaPipeline(gemini_client=_FakeGeminiClient()),
        domain=RecognitionDomain.FLORA_FAUNA,
    )
    app.state.pipeline_registry = registry
    app.state.router_registry.register(_StubFloraFaunaRouter())

    client = TestClient(app)
    resp = client.post(
        "/v1/recognize",
        json={
            "input": {"image_reference": "fixture://elephant.jpg"},
            "strategy_id": "stub_flora_fauna_router",
            "threshold": 0.5,
        },
        headers={"Authorization": "Bearer test-token"},
    )
    assert resp.status_code == 200
    body = resp.json()
    assert body["action"] == "auto_dispatch"
    assert "flora_fauna" in body["results"]
    assert body["results"]["flora_fauna"]["payload"]["scientific_name"] == (
        "Elephas maximus"
    )
