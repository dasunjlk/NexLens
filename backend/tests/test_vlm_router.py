import base64
import json
import sys
from pathlib import Path

import httpx
import pytest
from pydantic import SecretStr

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.config.settings import ProxySettings
from app.schemas.contracts import (
    ContextEnvelope,
    PipelineInput,
    RecognitionDomain,
    RouterStrategy,
)
from app.services.gemini_client import GeminiClient, GeminiUnavailableError
from app.services.router import RouterStrategyRegistry
from app.services.vlm_router import (
    VisionClassifierStrategy,
    VlmRouterConfig,
    calibrate_confidence,
    register_vlm_strategy,
)

FIXTURE_PATH = Path(__file__).resolve().parent / "fixtures" / "vlm_router_cases.json"
SAMPLE_IMAGE_B64 = base64.b64encode(b"\xff\xd8\xff\xe0test-jpeg").decode("ascii")


def _make_gemini_client(
    response_payload: dict | None = None,
    *,
    status_code: int = 200,
) -> GeminiClient:
    def handler(request: httpx.Request) -> httpx.Response:
        if status_code != 200:
            return httpx.Response(status_code=status_code, json={"error": "upstream"})
        return httpx.Response(
            status_code=200,
            json={
                "candidates": [
                    {
                        "content": {
                            "parts": [{"text": json.dumps(response_payload)}],
                        },
                        "finishReason": "STOP",
                    }
                ],
                "modelVersion": "gemini-2.5-flash",
            },
        )

    settings = ProxySettings(
        gemini_api_key=SecretStr("test-key"),
        gemini_max_retries=0,
    )
    return GeminiClient(
        settings=settings,
        transport_factory=lambda: httpx.MockTransport(handler),
    )


@pytest.mark.parametrize(
    "case_name",
    [
        "prepared_food_single",
        "flora_fauna_single",
        "multi_label_text_and_equation",
        "low_confidence_unresolved",
        "duplicate_domain_keeps_highest",
    ],
)
def test_vlm_router_matches_fixtures(case_name: str) -> None:
    cases = json.loads(FIXTURE_PATH.read_text(encoding="utf-8"))
    case = cases[case_name]

    client = _make_gemini_client({"candidates": case["candidates"]})
    strategy = VisionClassifierStrategy(
        gemini_client=client,
        config=VlmRouterConfig(),
    )
    pipeline_input = PipelineInput(
        image_reference="capture://frame_vlm.jpg",
        context=ContextEnvelope(
            metadata={
                "image_base64": SAMPLE_IMAGE_B64,
                "image_mime_type": "image/jpeg",
            }
        ),
    )

    output = strategy.route(pipeline_input)

    assert output.strategy == RouterStrategy.VISION_CLASSIFIER
    assert output.unresolved is case["expected_unresolved"]
    assert [d.value for d in output.selected_domains] == case[
        "expected_selected_domains"
    ]
    assert output.model_version == "vlm-gemini-v1"
    assert output.latency_ms is not None and output.latency_ms >= 0.0


@pytest.mark.anyio
async def test_vlm_router_async_and_registry() -> None:
    client = _make_gemini_client(
        {
            "candidates": [
                {
                    "domain": "prepared_food",
                    "confidence": 0.9,
                    "label": "curry_bowl",
                    "rationale": "Plated dish",
                }
            ]
        }
    )
    registry = RouterStrategyRegistry()
    strategy = register_vlm_strategy(
        registry,
        gemini_client=client,
        config=VlmRouterConfig(model_version="vlm-gemini-v1.2"),
    )

    pipeline_input = PipelineInput(image_reference="capture://async_test.jpg")
    async_output = await strategy.route_async(pipeline_input)
    sync_output = registry.route_with("vision_classifier", pipeline_input)

    assert async_output.selected_domains == [RecognitionDomain.PREPARED_FOOD]
    assert sync_output.selected_domains == [RecognitionDomain.PREPARED_FOOD]
    assert sync_output.model_version == "vlm-gemini-v1.2"


def test_vlm_router_fail_soft_and_strict_error_modes() -> None:
    failing_client = _make_gemini_client(status_code=503)
    pipeline_input = PipelineInput(image_reference="capture://err.jpg")

    fail_soft_strategy = VisionClassifierStrategy(
        gemini_client=failing_client,
        config=VlmRouterConfig(fail_soft_on_error=True),
    )
    output = fail_soft_strategy.route(pipeline_input)
    assert output.unresolved is True
    assert output.candidates == []
    assert output.general_description_fallback is True

    strict_strategy = VisionClassifierStrategy(
        gemini_client=failing_client,
        config=VlmRouterConfig(fail_soft_on_error=False),
    )
    with pytest.raises(GeminiUnavailableError):
        strict_strategy.route(pipeline_input)


def test_vlm_router_handles_invalid_image_base64_fail_soft() -> None:
    client = _make_gemini_client({"candidates": []})
    bad_input = PipelineInput(
        image_reference="capture://bad_b64.jpg",
        context=ContextEnvelope(
            metadata={
                "image_base64": "not-valid-base64!!!",
                "image_mime_type": "image/jpeg",
            }
        ),
    )

    fail_soft_strategy = VisionClassifierStrategy(
        gemini_client=client,
        config=VlmRouterConfig(fail_soft_on_error=True),
    )
    output = fail_soft_strategy.route(bad_input)
    assert output.unresolved is True
    assert output.candidates == []

    strict_strategy = VisionClassifierStrategy(
        gemini_client=client,
        config=VlmRouterConfig(fail_soft_on_error=False),
    )
    with pytest.raises(ValueError):
        strict_strategy.route(bad_input)


def test_calibrate_confidence_temperature_scaling() -> None:
    assert calibrate_confidence(0.8, 1.0) == 0.8
    softened = calibrate_confidence(0.9, 2.0)
    assert 0.5 < softened < 0.9
    sharpened = calibrate_confidence(0.8, 0.5)
    assert sharpened > 0.8
