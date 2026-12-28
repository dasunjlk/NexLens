import base64
import json

import httpx
import pytest
from pydantic import SecretStr

from app.config.settings import ProxySettings
from app.schemas.contracts import ContextEnvelope, PipelineInput, RecognitionDomain
from app.services.equation_pipeline import EquationPipeline, _format_math_display
from app.services.gemini_client import GeminiClient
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
    assert result.payload["parsed_expression"] == "2x + 4 = 10"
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
    assert result.payload["parsed_expression"] == "x² - 5x + 6 = 0"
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


def _make_gemini_client(
    response_payload: dict | None = None,
    *,
    status_code: int = 200,
    captured_bodies: list[dict] | None = None,
) -> GeminiClient:
    def handler(request: httpx.Request) -> httpx.Response:
        if captured_bodies is not None:
            captured_bodies.append(json.loads(request.content.decode("utf-8")))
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


def test_equation_pipeline_extracts_from_gemini_with_image_and_solves() -> None:
    sample_b64 = base64.b64encode(b"\xff\xd8\xff\xe0equation-jpeg").decode("ascii")
    captured_bodies: list[dict] = []
    client = _make_gemini_client(
        {"expression": "3*x - 5 = 7", "confidence": 0.92},
        captured_bodies=captured_bodies,
    )
    pipeline = EquationPipeline(gemini_client=client)
    pipeline_input = PipelineInput(
        image_reference="eq_camera.jpg",
        context=ContextEnvelope(
            metadata={
                "image_base64": sample_b64,
                "image_mime_type": "image/jpeg",
            }
        ),
    )

    result = pipeline.recognize(pipeline_input)

    assert len(captured_bodies) == 1
    parts = captured_bodies[0]["contents"][0]["parts"]
    assert parts[1]["inline_data"] == {
        "mime_type": "image/jpeg",
        "data": sample_b64,
    }
    assert result.unresolved is False
    assert result.domain is RecognitionDomain.EQUATION
    assert result.tier_used == "gemini_vision_plus_sympy"
    assert result.confidence == pytest.approx(0.92)
    assert result.payload["answer"] == "x = 4"


def test_equation_pipeline_degrades_fail_soft_on_gemini_error() -> None:
    client = _make_gemini_client(status_code=503)
    pipeline = EquationPipeline(gemini_client=client)
    pipeline_input = PipelineInput(image_reference="eq_camera_err.jpg")

    result = pipeline.recognize(pipeline_input)

    assert result.unresolved is True
    assert result.domain is None
    assert any("Gemini parse failed" in w for w in result.warnings)


def test_equation_pipeline_rejects_oversized_expression() -> None:
    pipeline = EquationPipeline()
    long_expr = " + ".join(["x"] * 60) + " = 0"
    result = pipeline.recognize(
        PipelineInput(
            image_reference="long_eq.png",
            context=ContextEnvelope(text_context=long_expr),
        )
    )

    assert result.domain is RecognitionDomain.EQUATION
    assert result.payload["answer"] is None
    assert "max length" in result.payload["error"]


def test_equation_pipeline_rejects_large_exponent() -> None:
    pipeline = EquationPipeline()
    result = pipeline.recognize(
        PipelineInput(
            image_reference="big_exp.png",
            context=ContextEnvelope(text_context="(x + y + z)^30 = 0"),
        )
    )

    assert result.domain is RecognitionDomain.EQUATION
    assert result.payload["answer"] is None
    assert "Exponent exceeds" in result.payload["error"]


def test_equation_pipeline_rejects_excessive_ast_complexity() -> None:
    pipeline = EquationPipeline()
    # Under 200 chars, but well over 120 AST nodes.
    complex_expr = "+".join(["x"] * 65)
    assert len(complex_expr) <= 200
    result = pipeline.recognize(
        PipelineInput(
            image_reference="complex_eq.png",
            context=ContextEnvelope(text_context=complex_expr),
        )
    )

    assert result.domain is RecognitionDomain.EQUATION
    assert result.payload["answer"] is None
    assert "AST node complexity" in result.payload["error"]


@pytest.mark.parametrize(
    "payload",
    [
        "().__class__.__base__.__subclasses__()",
        "len(().__class__.__base__.__subclasses__())",
        "__import__('os').system('echo hacked')",
        "eval('1+1')",
        "exec('import os')",
        "open('/etc/passwd')",
        "'hello'",
        "sin(x=1)",
    ],
)
def test_equation_pipeline_rejects_unsafe_expressions(payload: str) -> None:
    pipeline = EquationPipeline()
    pipeline_input = PipelineInput(
        image_reference="unsafe_eq.png",
        context=ContextEnvelope(text_context=payload),
    )

    result = pipeline.recognize(pipeline_input)

    assert result.domain is RecognitionDomain.EQUATION
    assert result.payload["answer"] is None
    assert result.payload["error"]
    assert result.confidence <= 0.35
    assert any("Symbolic solve fallback" in w for w in result.warnings)


def test_equation_pipeline_solves_unicode_and_simple_latex() -> None:
    pipeline = EquationPipeline()

    frac_res = pipeline.recognize(
        PipelineInput(
            image_reference="frac.png",
            context=ContextEnvelope(text_context=r"\frac{1}{2}x + 1 = 3"),
        )
    )
    assert frac_res.payload["answer"] == "x = 4"

    sqrt_res = pipeline.recognize(
        PipelineInput(
            image_reference="sqrt.png",
            context=ContextEnvelope(text_context="√x = 4"),
        )
    )
    assert sqrt_res.payload["answer"] == "x = 16"

    sup_res = pipeline.recognize(
        PipelineInput(
            image_reference="sup.png",
            context=ContextEnvelope(text_context="x² - 4 = 0"),
        )
    )
    assert "-2" in sup_res.payload["solutions"]
    assert "2" in sup_res.payload["solutions"]


@pytest.mark.parametrize(
    ("expr", "expected_error_substr"),
    [
        ("∫ x^2 dx", "Integrals"),
        ("1/0", "Undefined"),
        ("sin(x^3) + cos(x^2) + exp(x) = x^4", ""),
    ],
)
def test_equation_pipeline_handles_unsupported_and_undefined_gracefully(
    expr: str,
    expected_error_substr: str,
) -> None:
    pipeline = EquationPipeline()
    result = pipeline.recognize(
        PipelineInput(
            image_reference="edge_eq.png",
            context=ContextEnvelope(text_context=expr),
        )
    )

    assert result.domain is RecognitionDomain.EQUATION
    assert result.payload["answer"] is None
    assert result.confidence <= 0.35
    assert any("Symbolic solve fallback" in w for w in result.warnings)
    if expected_error_substr:
        assert expected_error_substr in result.payload["error"]


@pytest.mark.parametrize(
    ("raw", "expected"),
    [
        ("2*x*y", "2xy"),
        ("2*3", "2 × 3"),
        ("x**2", "x²"),
        ("x**(-1)", "x⁻¹"),
        ("12/(2*y + 3)", "12/(2y + 3)"),
        ("-3*x + 2*y", "-3x + 2y"),
    ],
)
def test_format_math_display_formats_readable_notation(
    raw: str,
    expected: str,
) -> None:
    assert _format_math_display(raw) == expected


def test_equation_pipeline_displays_pretty_math_without_python_operators() -> None:
    pipeline = EquationPipeline()
    result = pipeline.recognize(
        PipelineInput(
            image_reference="pretty.png",
            context=ContextEnvelope(text_context="2*x*y + 3*x = 12"),
        )
    )

    assert result.payload["parsed_expression"] == "2xy + 3x = 12"
    assert "**" not in result.payload["parsed_expression"]
    assert "*" not in result.payload["parsed_expression"]
    assert "*" not in result.payload["answer"]
    for step in result.payload["steps"]:
        assert "**" not in step["math"]
        assert "*" not in step["math"]


@pytest.mark.parametrize("expr", ["2x + 3| = 7", "|2x + 3 = 7"])
def test_equation_pipeline_strips_stray_cursor_bar(expr: str) -> None:
    pipeline = EquationPipeline()
    result = pipeline.recognize(
        PipelineInput(
            image_reference="cursor_eq.png",
            context=ContextEnvelope(text_context=expr),
        )
    )

    assert result.domain is RecognitionDomain.EQUATION
    assert result.payload["answer"] == "x = 2"
    assert result.confidence == pytest.approx(0.95)


def test_equation_pipeline_prefers_gemini_vision_over_ocr_when_image_present() -> None:
    sample_b64 = base64.b64encode(b"\xff\xd8\xff\xe0equation-jpeg").decode("ascii")
    captured_bodies: list[dict] = []
    client = _make_gemini_client(
        {"expression": "2*x + 3 = 7", "confidence": 0.94},
        captured_bodies=captured_bodies,
    )
    pipeline = EquationPipeline(gemini_client=client)
    result = pipeline.recognize(
        PipelineInput(
            image_reference="eq_camera.jpg",
            context=ContextEnvelope(
                text_context="2x + 3| = 7",
                metadata={
                    "image_base64": sample_b64,
                    "image_mime_type": "image/jpeg",
                },
            ),
        )
    )

    assert len(captured_bodies) == 1
    body_text = json.dumps(captured_bodies[0]).lower()
    assert "cursor" in body_text
    assert result.tier_used == "gemini_vision_plus_sympy"
    assert result.payload["answer"] == "x = 2"


def test_equation_pipeline_uses_user_edited_text_over_image() -> None:
    sample_b64 = base64.b64encode(b"\xff\xd8\xff\xe0equation-jpeg").decode("ascii")
    captured_bodies: list[dict] = []
    client = _make_gemini_client(
        {"expression": "9*x = 9", "confidence": 0.9},
        captured_bodies=captured_bodies,
    )
    pipeline = EquationPipeline(gemini_client=client)
    result = pipeline.recognize(
        PipelineInput(
            image_reference="eq_camera.jpg",
            context=ContextEnvelope(
                text_context="2*x + 3 = 7",
                metadata={
                    "image_base64": sample_b64,
                    "image_mime_type": "image/jpeg",
                    "user_edited": True,
                },
            ),
        )
    )

    assert len(captured_bodies) == 0
    assert result.payload["answer"] == "x = 2"


@pytest.mark.parametrize(
    ("expr", "metadata"),
    [
        ("2*x + 4 = 10", {"confirm_only": True}),
        ("2^3 + 1", {"solve": False}),
    ],
)
def test_equation_pipeline_confirm_only_skips_solving(
    expr: str,
    metadata: dict[str, object],
) -> None:
    pipeline = EquationPipeline()
    result = pipeline.recognize(
        PipelineInput(
            image_reference="confirm_eq.png",
            context=ContextEnvelope(text_context=expr, metadata=metadata),
        )
    )

    assert result.domain is RecognitionDomain.EQUATION
    assert result.payload["awaiting_confirmation"] is True
    assert result.payload["answer"] is None
    assert result.payload["solutions"] == []
    assert len(result.payload["steps"]) == 1
    assert result.payload["confirmation_prompt"]


def test_equation_pipeline_solves_two_variable_linear_system() -> None:
    pipeline = EquationPipeline()
    result = pipeline.recognize(
        PipelineInput(
            image_reference="system_eq.png",
            context=ContextEnvelope(text_context="x + y = 5, x - y = 1"),
        )
    )

    assert result.domain is RecognitionDomain.EQUATION
    assert result.payload["variables"] == ["x", "y"]
    assert "x = 3" in result.payload["answer"]
    assert "y = 2" in result.payload["answer"]


def test_equation_pipeline_prefers_x_and_supports_solve_for_override() -> None:
    pipeline = EquationPipeline()

    default_res = pipeline.recognize(
        PipelineInput(
            image_reference="multivar.png",
            context=ContextEnvelope(text_context="a*b + 2*x = 10"),
        )
    )
    assert default_res.payload["answer"].startswith("x = ")

    override_res = pipeline.recognize(
        PipelineInput(
            image_reference="multivar.png",
            context=ContextEnvelope(
                text_context="a*b + 2*x = 10",
                metadata={"solve_for": "a"},
            ),
        )
    )
    assert override_res.payload["answer"].startswith("a = ")


def test_equation_pipeline_approximates_crootof_quintic_solutions() -> None:
    pipeline = EquationPipeline()
    result = pipeline.recognize(
        PipelineInput(
            image_reference="quintic.png",
            context=ContextEnvelope(
                text_context="x^5 + 3*x^4 - 7*x^3 + 2*x^2 - x + 1 = 0"
            ),
        )
    )

    assert result.domain is RecognitionDomain.EQUATION
    assert result.payload["answer"] is not None
    assert "CRootOf" not in result.payload["answer"]
    for sol in result.payload["solutions"]:
        assert "CRootOf" not in sol
