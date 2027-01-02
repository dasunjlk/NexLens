from fastapi.testclient import TestClient

from app.config import ProxySettings
from app.main import create_app
from app.schemas.proxy import GeminiGenerateResponse, GeminiUsage
from app.services.auth import AuthenticatedUser, require_authenticated_user
from app.services.cost_tracking import CostTracker, estimate_cost_usd


def test_estimate_cost_usd_known_and_unknown_models() -> None:
    # (1000 / 1M) * 0.15 + (500 / 1M) * 0.60 = 0.00045
    assert estimate_cost_usd("gemini-2.5-flash", 1000, 500) == 0.00045
    assert estimate_cost_usd("unknown-model", 1000, 500) == 0.0
    assert estimate_cost_usd(None, 1000, 500) == 0.0


def test_cost_tracker_ring_buffer_and_total() -> None:
    tracker = CostTracker(max_records=2)
    tracker.record(
        request_id="r1",
        method="GET",
        path="/health",
        status_code=200,
        latency_ms=1.2,
        model="gemini-2.5-flash",
        prompt_tokens=1_000_000,
        completion_tokens=0,
    )
    tracker.record(
        request_id="r2",
        method="GET",
        path="/health",
        status_code=200,
        latency_ms=2.3,
        model="gemini-2.5-flash",
        prompt_tokens=1_000_000,
        completion_tokens=0,
    )
    tracker.record(
        request_id="r3",
        method="GET",
        path="/health",
        status_code=200,
        latency_ms=3.4,
        model="gemini-2.5-flash",
        prompt_tokens=1_000_000,
        completion_tokens=0,
    )

    recent = tracker.recent()
    assert [r.request_id for r in recent] == ["r2", "r3"]
    assert tracker.total_estimated_cost_usd() == 0.3


def test_middleware_headers_on_health_and_422_error() -> None:
    app = create_app(settings=ProxySettings())
    app.dependency_overrides[require_authenticated_user] = lambda: AuthenticatedUser(
        user_id="user-123",
    )
    client = TestClient(app)

    ok_resp = client.get("/health", headers={"X-Request-ID": "req-health-1"})
    assert ok_resp.status_code == 200
    assert ok_resp.headers["X-Request-ID"] == "req-health-1"
    assert float(ok_resp.headers["X-Response-Time-Ms"]) >= 0.0

    err_resp = client.post("/v1/gemini/generate", json={})
    assert err_resp.status_code == 422
    assert "X-Request-ID" in err_resp.headers
    assert "X-Response-Time-Ms" in err_resp.headers

    records = app.state.cost_tracker.recent()
    assert len(records) == 2
    assert records[0].outcome == "ok"
    assert records[1].outcome == "error"


def test_gemini_generate_records_usage_and_cost() -> None:
    class FakeGeminiClient:
        async def generate(self, payload):
            del payload
            return GeminiGenerateResponse(
                text="ok",
                model="gemini-2.5-flash",
                finish_reason="STOP",
                usage=GeminiUsage(
                    prompt_tokens=10_000,
                    completion_tokens=5_000,
                    total_tokens=15_000,
                ),
            )

    app = create_app(
        settings=ProxySettings(),
        gemini_client=FakeGeminiClient(),  # type: ignore[arg-type]
    )
    app.dependency_overrides[require_authenticated_user] = lambda: AuthenticatedUser(
        user_id="user-123",
    )
    client = TestClient(app)

    resp = client.post(
        "/v1/gemini/generate",
        json={"prompt": "hello"},
        headers={"X-Request-ID": "req-gem-1"},
    )
    assert resp.status_code == 200
    assert resp.headers["X-Request-ID"] == "req-gem-1"

    rec = app.state.cost_tracker.recent()[-1]
    assert rec.request_id == "req-gem-1"
    assert rec.model == "gemini-2.5-flash"
    assert rec.prompt_tokens == 10_000
    assert rec.completion_tokens == 5_000
    assert rec.total_tokens == 15_000
    assert rec.estimated_cost_usd == 0.0045
    assert rec.outcome == "ok"
