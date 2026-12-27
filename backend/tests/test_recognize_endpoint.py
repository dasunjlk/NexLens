from typing import cast

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.main import create_app
from app.schemas.contracts import (
    ContextEnvelope,
    PipelineInput,
    RecognitionDomain,
    RouterCandidate,
    RouterOutput,
    RouterStrategy,
)
from app.services.router import BaseRouterStrategy, RouterStrategyMetadata


class StubRouterStrategy(BaseRouterStrategy):
    def __init__(self, output: RouterOutput) -> None:
        self._output = output
        self._meta = RouterStrategyMetadata(
            strategy_id="stub_router",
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
            strategy=self._output.strategy,
            candidates=self._output.candidates,
            threshold=0.5 if threshold is None else threshold,
        )


def _auth_headers() -> dict[str, str]:
    return {"Authorization": "Bearer test-token"}


def _build_client(monkeypatch: object) -> TestClient:
    del monkeypatch
    from app.routers import recognize as recognize_module
    from app.services import auth as auth_module

    class DummyUser:
        user_id = "user-123"

    async def fake_auth(
        settings: object = None,
        authorization: str | None = None,
    ) -> DummyUser:
        del settings, authorization
        return DummyUser()

    app = create_app()
    app.dependency_overrides[recognize_module.require_authenticated_user] = fake_auth
    app.dependency_overrides[auth_module.require_authenticated_user] = fake_auth
    return TestClient(app)


def test_recognize_auto_dispatch_equation_pipeline(monkeypatch: object) -> None:
    client = _build_client(monkeypatch)
    payload = {
        "input": {
            "image_reference": "img://equation-1",
            "context": {
                "metadata": {"ocr": {"text": "2x + 4 = 10", "blocks": ["2x + 4 = 10"]}}
            },
        },
        "strategy_id": "deterministic_prefilter",
    }

    resp = client.post("/v1/recognize", json=payload, headers=_auth_headers())
    assert resp.status_code == 200
    body = resp.json()
    assert body["action"] == "auto_dispatch"
    assert "equation" in body["results"]
    eq_result = body["results"]["equation"]
    assert isinstance(eq_result["payload"], dict)
    assert 0.0 <= eq_result["confidence"] <= 1.0


def test_recognize_low_confidence_asks_user(monkeypatch: object) -> None:
    client = _build_client(monkeypatch)
    stub = StubRouterStrategy(
        RouterOutput(
            strategy=RouterStrategy.DETERMINISTIC_PREFILTER,
            candidates=[
                RouterCandidate(
                    domain=RecognitionDomain.EQUATION,
                    confidence=0.25,
                    rationale="weak_signal",
                )
            ],
            threshold=0.5,
        )
    )
    cast_app = cast(FastAPI, client.app)
    cast_app.state.router_registry.register(stub)

    payload = {
        "input": {
            "image_reference": "img://ambiguous-1",
            "context": ContextEnvelope().model_dump(),
        },
        "strategy_id": "stub_router",
        "threshold": 0.5,
    }

    resp = client.post("/v1/recognize", json=payload, headers=_auth_headers())
    assert resp.status_code == 200
    body = resp.json()
    assert body["action"] == "ask_user"
    assert body["results"] == {}
    assert len(body["prompt_candidates"]) == 1
    assert body["prompt_candidates"][0]["domain"] == "equation"


def test_recognize_manual_domain_override(monkeypatch: object) -> None:
    client = _build_client(monkeypatch)
    payload = {
        "input": {
            "image_reference": "img://forced-equation",
            "context": {
                "metadata": {"ocr": {"text": "x^2 - 9 = 0", "blocks": ["x^2 - 9 = 0"]}}
            },
        },
        "override_domain": "equation",
    }

    resp = client.post("/v1/recognize", json=payload, headers=_auth_headers())
    assert resp.status_code == 200
    body = resp.json()
    assert body["action"] == "auto_dispatch"
    assert "equation" in body["results"]


def test_recognize_unknown_strategy_returns_400(monkeypatch: object) -> None:
    client = _build_client(monkeypatch)
    payload = {
        "input": {"image_reference": "img://sample-1"},
        "strategy_id": "nonexistent_strategy",
    }

    resp = client.post("/v1/recognize", json=payload, headers=_auth_headers())
    assert resp.status_code == 400


def test_recognize_surfaces_degraded_reason_and_router_warnings(
    monkeypatch: object,
) -> None:
    client = _build_client(monkeypatch)
    stub = StubRouterStrategy(
        RouterOutput(
            strategy=RouterStrategy.VISION_CLASSIFIER,
            candidates=[],
            threshold=0.5,
        )
    )
    stub.last_degraded_reason = "vlm_upstream_unavailable"  # type: ignore[attr-defined]
    cast_app = cast(FastAPI, client.app)
    cast_app.state.router_registry.register(stub)

    payload = {
        "input": {
            "image_reference": "img://degraded-1",
            "context": ContextEnvelope().model_dump(),
        },
        "strategy_id": "stub_router",
        "threshold": 0.5,
    }

    resp = client.post("/v1/recognize", json=payload, headers=_auth_headers())
    assert resp.status_code == 200
    body = resp.json()
    assert body["degraded_reason"] == "vlm_upstream_unavailable"
    assert body["router_warnings"] == ["router_degraded:vlm_upstream_unavailable"]


def test_recognize_rejects_oversized_image_base64(monkeypatch: object) -> None:
    import base64

    from app.config import ProxySettings
    from app.routers import recognize as recognize_module
    from app.services import auth as auth_module

    class DummyUser:
        user_id = "user-123"

    async def fake_auth(
        settings: object = None,
        authorization: str | None = None,
    ) -> DummyUser:
        del settings, authorization
        return DummyUser()

    app = create_app(settings=ProxySettings(max_image_base64_length=64))
    app.dependency_overrides[recognize_module.require_authenticated_user] = fake_auth
    app.dependency_overrides[auth_module.require_authenticated_user] = fake_auth
    client = TestClient(app)

    oversized_b64 = base64.b64encode(b"x" * 90).decode("ascii")
    payload = {
        "input": {
            "image_reference": "img://oversized",
            "context": {
                "metadata": {
                    "image_base64": oversized_b64,
                    "image_mime_type": "image/jpeg",
                }
            },
        },
        "strategy_id": "deterministic_prefilter",
    }

    resp = client.post("/v1/recognize", json=payload, headers=_auth_headers())
    assert resp.status_code == 413


def test_recognize_isbn13_barcode_routes_to_packaged_product(
    monkeypatch: object,
) -> None:
    client = _build_client(monkeypatch)
    payload = {
        "input": {
            "image_reference": "img://isbn-9780201379624",
            "context": {
                "metadata": {
                    "barcodes": [
                        {
                            "value": "9780201379624",
                            "format": "ean13",
                            "is_valid": True,
                        }
                    ],
                    "ocr": {"text": "9780201379624", "blocks": ["9780201379624"]},
                }
            },
        },
        "strategy_id": "deterministic_prefilter",
    }

    resp = client.post("/v1/recognize", json=payload, headers=_auth_headers())
    assert resp.status_code == 200
    body = resp.json()
    assert body["action"] == "auto_dispatch"
    assert body["router_output"]["selected_domains"][0] == "packaged_product"
    assert body["results"] == {}
    assert (
        body["errors"]["packaged_product"]
        == "No pipeline registered for domain 'packaged_product'"
    )
