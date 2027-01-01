from __future__ import annotations

import ast
import asyncio
import concurrent.futures
import json
import multiprocessing
import re
import tokenize
from collections.abc import Callable, Coroutine
from typing import Any, TypeVar

import sympy as sp  # type: ignore[import-untyped]
from sympy.parsing.sympy_parser import (  # type: ignore[import-untyped]
    convert_xor,
    implicit_multiplication_application,
    parse_expr,
    standard_transformations,
)

from app.schemas.contracts import (
    PipelineInput,
    RecognitionDomain,
    SourceAttribution,
    UnifiedResult,
)
from app.services.gemini_client import GeminiClient, GeminiClientError
from app.services.pipeline import BasePipeline, PipelineHealth, PipelineMetadata

_T = TypeVar("_T")
EquationParserFn = Callable[[PipelineInput], Coroutine[Any, Any, tuple[str, float]]]

EQUATION_EXTRACTION_SCHEMA: dict[str, Any] = {
    "type": "object",
    "properties": {
        "expression": {"type": "string", "minLength": 1},
        "confidence": {"type": "number", "minimum": 0.0, "maximum": 1.0},
    },
    "required": ["expression", "confidence"],
    "additionalProperties": False,
}

_SYMPY_TRANSFORMS = standard_transformations + (
    implicit_multiplication_application,
    convert_xor,
)

_MAX_EXPRESSION_LENGTH = 200
_MAX_AST_NODES = 120
_MAX_EXPONENT_MAGNITUDE = 12
_SOLVE_TIMEOUT_SECONDS = 4.0

_DEFAULT_ALLOWED_VARS: set[str] = set("xyzabctnm")

_FORBIDDEN_TEXT_RE = re.compile(
    r"__|\[|\]|\{|\}|;|\\|\b(import|from|eval|exec|open|compile|globals|locals|vars|getattr|setattr|delattr|lambda)\b",
    re.IGNORECASE,
)

_ALLOWED_MATH_FUNCS: dict[str, Any] = {
    "sin": sp.sin,
    "cos": sp.cos,
    "tan": sp.tan,
    "log": sp.log,
    "ln": sp.log,
    "exp": sp.exp,
    "sqrt": sp.sqrt,
    "abs": sp.Abs,
}

_ALLOWED_MATH_CONSTANTS: dict[str, Any] = {
    "pi": sp.pi,
    "e": sp.E,
}


class UnsafeExpressionError(ValueError):
    """Raised when math input contains disallowed syntax or identifiers."""


def _validate_safe_math_text(expr_text: str, allowed_vars: set[str]) -> None:
    if _FORBIDDEN_TEXT_RE.search(expr_text):
        raise UnsafeExpressionError("Disallowed token or identifier in expression.")

    try:
        tree = ast.parse(expr_text, mode="eval")
    except SyntaxError as exc:
        raise UnsafeExpressionError("Invalid mathematical expression syntax.") from exc

    allowed_names = (
        allowed_vars | set(_ALLOWED_MATH_FUNCS) | set(_ALLOWED_MATH_CONSTANTS)
    )
    allowed_ops = (
        ast.Add,
        ast.Sub,
        ast.Mult,
        ast.Div,
        ast.Pow,
        ast.UAdd,
        ast.USub,
        ast.Load,
    )

    for node in ast.walk(tree):
        if isinstance(node, (ast.Expression, ast.BinOp, ast.UnaryOp)):
            continue
        if isinstance(node, allowed_ops):
            continue
        if isinstance(node, ast.Constant):
            if isinstance(node.value, bool) or not isinstance(node.value, (int, float)):
                raise UnsafeExpressionError("Only numeric constants are allowed.")
        elif isinstance(node, ast.Name):
            if node.id not in allowed_names:
                raise UnsafeExpressionError(f"Unknown identifier: {node.id}")
        elif isinstance(node, ast.Call):
            if (
                not isinstance(node.func, ast.Name)
                or node.func.id not in _ALLOWED_MATH_FUNCS
            ):
                raise UnsafeExpressionError("Disallowed function call.")
            if node.keywords:
                raise UnsafeExpressionError("Keyword arguments are not allowed.")
        else:
            raise UnsafeExpressionError(f"Disallowed syntax: {type(node).__name__}")


def _safe_parse_expr(
    text: str,
    *,
    transformations: tuple[Any, ...] = (),
    allowed_vars: set[str] | None = None,
) -> sp.Expr:
    cleaned = (text or "").strip()
    if not cleaned:
        raise UnsafeExpressionError("Empty expression.")

    vars_set = {v for v in (allowed_vars or set()) if re.fullmatch(r"[a-zA-Z]", v)}
    _validate_safe_math_text(cleaned, vars_set)

    local_dict: dict[str, Any] = {
        **{name: sp.Symbol(name) for name in vars_set},
        **_ALLOWED_MATH_FUNCS,
        **_ALLOWED_MATH_CONSTANTS,
    }

    try:
        parsed = parse_expr(
            cleaned,
            local_dict=local_dict,
            transformations=transformations,
            evaluate=False,
        )
    except Exception as exc:
        raise UnsafeExpressionError(
            f"Failed to safely parse expression: {exc}"
        ) from exc

    if not isinstance(parsed, sp.Basic):
        raise UnsafeExpressionError("Parsed object is not a valid SymPy expression.")
    return parsed


_UNICODE_SUPERSCRIPTS = {
    "⁰": "**0",
    "¹": "**1",
    "²": "**2",
    "³": "**3",
    "⁴": "**4",
    "⁵": "**5",
    "⁶": "**6",
    "⁷": "**7",
    "⁸": "**8",
    "⁹": "**9",
}

_FRAC_RE = re.compile(r"\\frac\{([^{}]+)\}\{([^{}]+)\}")
_SQRT_LATEX_RE = re.compile(r"\\sqrt\{([^{}]+)\}")
_SQRT_UNICODE_RE = re.compile(r"√\s*([a-zA-Z0-9_]+)")


def _convert_simple_latex(text: str) -> str:
    text = text.replace(r"\left", "").replace(r"\right", "")
    text = text.replace(r"\cdot", "*").replace(r"\times", "*").replace(r"\div", "/")
    for _ in range(5):
        updated = _FRAC_RE.sub(r"((\1)/(\2))", text)
        updated = _SQRT_LATEX_RE.sub(r"sqrt(\1)", updated)
        if updated == text:
            break
        text = updated
    return text


_SUPERSCRIPT_DIGITS = str.maketrans("0123456789-", "⁰¹²³⁴⁵⁶⁷⁸⁹⁻")


def _format_math_display(expr: sp.Expr | str) -> str:
    """Format a SymPy expression into readable math notation without Python operators."""
    text = expr if isinstance(expr, str) else sp.sstr(expr)

    # Convert **(-n) and **n exponents to Unicode superscripts.
    text = re.sub(
        r"\*\*\((-?\d+)\)",
        lambda m: m.group(1).translate(_SUPERSCRIPT_DIGITS),
        text,
    )
    text = re.sub(
        r"\*\*(-?\d+)",
        lambda m: m.group(1).translate(_SUPERSCRIPT_DIGITS),
        text,
    )

    # Number * number -> number × number.
    text = re.sub(r"(\d)\s*\*\s*(\d)", r"\1 × \2", text)

    # Implicit multiplication between numbers, variables, and parentheses.
    for _ in range(5):
        updated = re.sub(r"(\d)\s*\*\s*([a-zA-Z(])", r"\1\2", text)
        updated = re.sub(r"([a-zA-Z)])\s*\*\s*([a-zA-Z(])", r"\1\2", updated)
        if updated == text:
            break
        text = updated

    return text


def _normalize_math_text(raw: str) -> str:
    text = raw.strip()
    if "∫" in text or r"\int" in text:
        raise ValueError("Integrals (∫) are not supported yet.")

    text = _convert_simple_latex(text)

    replacements = {
        "−": "-",
        "–": "-",
        "—": "-",
        "×": "*",
        "·": "*",
        "÷": "/",
        "^": "**",
        **_UNICODE_SUPERSCRIPTS,
    }
    for old, new in replacements.items():
        text = text.replace(old, new)

    # Convert √(expr) -> sqrt(expr) and √x -> sqrt(x)
    text = text.replace("√(", "sqrt(")
    text = _SQRT_UNICODE_RE.sub(r"sqrt(\1)", text)

    # Make implicit multiplication explicit for AST validation (e.g., 2x -> 2*x, (1/2)x -> (1/2)*x)
    text = re.sub(r"(\d)\s*(?=[a-zA-Z(])", r"\1*", text)
    text = re.sub(r"\)\s*(?=[a-zA-Z0-9(])", ")*", text)

    # Strip stray unmatched '|' cursor artifacts (preserve paired absolute-value bars)
    if text.count("|") == 1:
        text = text.replace("|", "")

    # Collapse whitespace
    text = re.sub(r"\s+", " ", text).strip()
    return text


def _validate_expression_complexity(expr_text: str) -> None:
    if len(expr_text) > _MAX_EXPRESSION_LENGTH:
        raise ValueError(
            f"Expression exceeds max length ({_MAX_EXPRESSION_LENGTH} chars)."
        )

    try:
        tree = ast.parse(expr_text, mode="eval")
    except SyntaxError:
        return

    for node_count, node in enumerate(ast.walk(tree), start=1):
        if node_count > _MAX_AST_NODES:
            raise ValueError("Expression exceeds AST node complexity limit.")

        if (
            isinstance(node, ast.BinOp)
            and isinstance(node.op, ast.Pow)
            and isinstance(node.right, ast.Constant)
            and isinstance(node.right.value, (int, float))
            and not isinstance(node.right.value, bool)
            and abs(node.right.value) > _MAX_EXPONENT_MAGNITUDE
        ):
            raise ValueError(
                f"Exponent exceeds max magnitude ({_MAX_EXPONENT_MAGNITUDE})."
            )


def _format_solution(sol: Any) -> str:
    """Format a SymPy solution, approximating CRootOf numerically."""
    if isinstance(sol, sp.Basic) and sol.has(sp.CRootOf):
        numeric = sp.N(sol, 6)
        re_val, im_val = numeric.as_real_imag()
        if abs(float(im_val)) < 1e-10:
            return f"{float(re_val):.6g}"
        sign = "+" if float(im_val) >= 0 else "-"
        return f"{float(re_val):.6g} {sign} {abs(float(im_val)):.6g}i"
    return _format_math_display(sol)


def _select_target_symbol(
    symbols: list[sp.Symbol],
    solve_for: str | None = None,
) -> sp.Symbol:
    """Choose the variable to solve for, preferring explicit solve_for then x/y/z."""
    if solve_for:
        for sym in symbols:
            if sym.name == solve_for:
                return sym
    for preferred in ("x", "y", "z"):
        for sym in symbols:
            if sym.name == preferred:
                return sym
    return symbols[0]


def _solve_normalized_expression_worker(
    raw_expression: str,
    normalized: str,
    transforms: Any,
    confirm_only: bool = False,
    solve_for: str | None = None,
) -> dict[str, Any]:
    steps: list[dict[str, Any]] = [
        {
            "step": 1,
            "title": "Parse and confirm expression",
            "detail": (
                f"Parsed input '{raw_expression}' into normalized form "
                f"'{normalized}' for confirmation."
            ),
            "math": normalized,
        }
    ]

    if "=" in normalized and ("," in normalized or ";" in normalized):
        raw_parts = [p.strip() for p in re.split(r"[,;]", normalized) if p.strip()]
        if len(raw_parts) < 2 or len(raw_parts) > 4:
            raise ValueError(
                "System of equations must contain between 2 and 4 equations."
            )

        equations: list[sp.Eq] = []
        parsed_parts: list[str] = []
        for eq_text in raw_parts:
            eq_sides = eq_text.split("=")
            if len(eq_sides) != 2 or not eq_sides[0].strip() or not eq_sides[1].strip():
                raise ValueError(
                    "Each equation in a system must have exactly one '=' with both sides non-empty"
                )
            lhs_text = eq_sides[0].strip()
            rhs_text = eq_sides[1].strip()
            _validate_expression_complexity(lhs_text)
            _validate_expression_complexity(rhs_text)
            lhs_expr = _safe_parse_expr(
                lhs_text,
                transformations=transforms,
                allowed_vars=_DEFAULT_ALLOWED_VARS,
            )
            rhs_expr = _safe_parse_expr(
                rhs_text,
                transformations=transforms,
                allowed_vars=_DEFAULT_ALLOWED_VARS,
            )
            equations.append(sp.Eq(lhs_expr, rhs_expr))
            parsed_parts.append(
                f"{_format_math_display(lhs_expr)} = {_format_math_display(rhs_expr)}"
            )

        parsed_str = "; ".join(parsed_parts)
        symbols = sorted(
            {sym for eq in equations for sym in eq.free_symbols},
            key=lambda s: s.name,
        )
        steps[0][
            "detail"
        ] = f"Parsed system '{parsed_str}'. Confirm these equations before reviewing the solution."
        steps[0]["math"] = parsed_str

        if confirm_only:
            return {
                "raw_expression": raw_expression,
                "parsed_expression": parsed_str,
                "confirmation_prompt": f"Confirm system: {parsed_str}",
                "awaiting_confirmation": True,
                "variables": [s.name for s in symbols],
                "solutions": [],
                "answer": None,
                "steps": steps,
            }

        sols = sp.solve(equations, symbols, dict=True)
        formatted_sets: list[str] = []
        for sol_map in sols:
            assignments = [
                f"{sym.name} = {_format_solution(sol_map[sym])}"
                for sym in symbols
                if sym in sol_map
            ]
            if assignments:
                formatted_sets.append(", ".join(assignments))

        answer_str = (
            " ; ".join(formatted_sets)
            if formatted_sets
            else "No symbolic solution found"
        )
        steps.append(
            {
                "step": 2,
                "title": "Solve system of equations",
                "detail": f"Solved for {', '.join(s.name for s in symbols)}.",
                "math": answer_str,
            }
        )
        return {
            "raw_expression": raw_expression,
            "parsed_expression": parsed_str,
            "confirmation_prompt": f"Confirm system: {parsed_str}",
            "variables": [s.name for s in symbols],
            "solutions": formatted_sets,
            "answer": answer_str,
            "steps": steps,
        }

    if "=" in normalized:
        parts = normalized.split("=")
        if len(parts) != 2 or not parts[0].strip() or not parts[1].strip():
            raise ValueError(
                "Equation must have exactly one '=' with both sides non-empty"
            )

        lhs_text = parts[0].strip()
        rhs_text = parts[1].strip()
        _validate_expression_complexity(lhs_text)
        _validate_expression_complexity(rhs_text)

        lhs_expr = _safe_parse_expr(
            lhs_text,
            transformations=transforms,
            allowed_vars=_DEFAULT_ALLOWED_VARS,
        )
        rhs_expr = _safe_parse_expr(
            rhs_text,
            transformations=transforms,
            allowed_vars=_DEFAULT_ALLOWED_VARS,
        )
        equation = sp.Eq(lhs_expr, rhs_expr)
        parsed_str = (
            f"{_format_math_display(lhs_expr)} = {_format_math_display(rhs_expr)}"
        )
        steps[0][
            "detail"
        ] = f"Parsed equation '{parsed_str}'. Confirm this expression before reviewing the solution."
        steps[0]["math"] = parsed_str

        symbols = sorted(equation.free_symbols, key=lambda s: s.name)
        if confirm_only:
            return {
                "raw_expression": raw_expression,
                "parsed_expression": parsed_str,
                "confirmation_prompt": f"Confirm equation: {parsed_str}",
                "awaiting_confirmation": True,
                "variables": [s.name for s in symbols],
                "solutions": [],
                "answer": None,
                "steps": steps,
            }

        rearranged = sp.simplify(lhs_expr - rhs_expr)
        steps.append(
            {
                "step": 2,
                "title": "Move all terms to one side",
                "detail": "Rewrite the equation as f(x) = 0.",
                "math": f"{_format_math_display(rearranged)} = 0",
            }
        )
        if not symbols:
            is_true = bool(sp.simplify(equation))
            answer_str = "True identity" if is_true else "False statement (no solution)"
            steps.append(
                {
                    "step": 3,
                    "title": "Evaluate truth statement",
                    "detail": "No variable symbols present; checked equality directly.",
                    "math": answer_str,
                }
            )
            return {
                "raw_expression": raw_expression,
                "parsed_expression": parsed_str,
                "confirmation_prompt": f"Confirm equation: {parsed_str}",
                "variables": [],
                "solutions": [],
                "answer": answer_str,
                "steps": steps,
            }

        target_symbol = _select_target_symbol(symbols, solve_for)
        sols = sp.solve(equation, target_symbol)
        formatted_sols = [_format_solution(s) for s in sols]
        steps.append(
            {
                "step": 3,
                "title": f"Solve symbolically for {target_symbol.name}",
                "detail": f"Solved {parsed_str} for {target_symbol.name}.",
                "math": (
                    f"{target_symbol.name} = "
                    f"{', '.join(formatted_sols) if formatted_sols else 'no solution'}"
                ),
            }
        )

        answer_str = (
            f"{target_symbol.name} = {', '.join(formatted_sols)}"
            if formatted_sols
            else "No symbolic solution found"
        )
        return {
            "raw_expression": raw_expression,
            "parsed_expression": parsed_str,
            "confirmation_prompt": f"Confirm equation: {parsed_str}",
            "variables": [s.name for s in symbols],
            "solutions": formatted_sols,
            "answer": answer_str,
            "steps": steps,
        }

    _validate_expression_complexity(normalized)
    expr = _safe_parse_expr(
        normalized,
        transformations=transforms,
        allowed_vars=_DEFAULT_ALLOWED_VARS,
    )
    parsed_str = _format_math_display(expr)
    steps[0][
        "detail"
    ] = f"Parsed expression '{parsed_str}'. Confirm this expression before reviewing steps."
    steps[0]["math"] = parsed_str

    if confirm_only:
        return {
            "raw_expression": raw_expression,
            "parsed_expression": parsed_str,
            "confirmation_prompt": f"Confirm expression: {parsed_str}",
            "awaiting_confirmation": True,
            "variables": [
                s.name for s in sorted(expr.free_symbols, key=lambda s: s.name)
            ],
            "solutions": [],
            "answer": None,
            "steps": steps,
        }

    simplified = sp.simplify(expr)
    if simplified.has(sp.zoo) or simplified is sp.zoo:
        raise ZeroDivisionError("Undefined (division by zero).")
    if simplified.has(sp.nan) or simplified is sp.nan:
        raise ValueError("Undefined mathematical result (NaN).")
    steps.append(
        {
            "step": 2,
            "title": "Simplify expression symbolically",
            "detail": "Applied algebraic/symbolic simplification rules.",
            "math": _format_math_display(simplified),
        }
    )

    answer_str = _format_math_display(simplified)
    if not simplified.free_symbols:
        numeric_val = sp.N(simplified)
        steps.append(
            {
                "step": 3,
                "title": "Evaluate expression",
                "detail": "Computed exact and numeric value.",
                "math": f"{answer_str} (approx. {sp.sstr(numeric_val)})",
            }
        )
    else:
        steps.append(
            {
                "step": 3,
                "title": "Simplified form",
                "detail": "Expression contains symbolic variables.",
                "math": answer_str,
            }
        )

    return {
        "raw_expression": raw_expression,
        "parsed_expression": parsed_str,
        "confirmation_prompt": f"Confirm expression: {parsed_str}",
        "variables": [s.name for s in sorted(expr.free_symbols, key=lambda s: s.name)],
        "solutions": [answer_str],
        "answer": answer_str,
        "steps": steps,
    }


def _run_solver_with_timeout(
    raw_expression: str,
    normalized: str,
    *,
    confirm_only: bool = False,
    solve_for: str | None = None,
) -> dict[str, Any]:
    ctx = multiprocessing.get_context("spawn")
    executor = concurrent.futures.ProcessPoolExecutor(max_workers=1, mp_context=ctx)
    try:
        future = executor.submit(
            _solve_normalized_expression_worker,
            raw_expression,
            normalized,
            _SYMPY_TRANSFORMS,
            confirm_only,
            solve_for,
        )
        return future.result(timeout=_SOLVE_TIMEOUT_SECONDS)
    except concurrent.futures.TimeoutError as exc:
        processes = getattr(executor, "_processes", {})
        for proc in processes.values():
            if proc.is_alive():
                proc.kill()
        executor.shutdown(wait=False, cancel_futures=True)
        raise TimeoutError(
            f"Symbolic solver timed out after {_SOLVE_TIMEOUT_SECONDS:.1f}s."
        ) from exc
    finally:
        executor.shutdown(wait=False, cancel_futures=True)


class EquationPipeline(BasePipeline):
    """Parses printed math expressions, solves symbolically with SymPy, and explains steps."""

    def __init__(
        self,
        gemini_client: GeminiClient | None = None,
        parser_fn: EquationParserFn | None = None,
        pipeline_id: str = "equation_pipeline",
        version: str = "0.1.0",
        health_status: PipelineHealth = PipelineHealth.HEALTHY,
        health_message: str | None = None,
    ) -> None:
        self._gemini_client = gemini_client
        self._parser_fn = parser_fn
        self._metadata = PipelineMetadata(
            pipeline_id=pipeline_id,
            supported_domains=[RecognitionDomain.EQUATION],
            version=version,
            capabilities=[
                "parse_expression",
                "confirm_expression",
                "symbolic_solve",
                "step_by_step_explanation",
            ],
            health_status=health_status,
            health_message=health_message,
        )

    @property
    def metadata(self) -> PipelineMetadata:
        return self._metadata

    def recognize(self, pipeline_input: PipelineInput) -> UnifiedResult:
        raw_expression, parse_confidence, warnings, source = self._extract_expression(
            pipeline_input
        )

        if not raw_expression:
            return UnifiedResult(
                domain=None,
                entity=None,
                label="Unresolved equation",
                payload={"reason": "no_expression_found"},
                confidence=0.0,
                data_source=None,
                tier_used="symbolic_sympy",
                unresolved=True,
                uncertainty=1.0,
                warnings=warnings or ["Could not extract a mathematical expression."],
            )

        metadata = pipeline_input.context.metadata
        confirm_only = bool(metadata.get("confirm_only")) or (
            metadata.get("solve") is False
        )
        raw_solve_for = metadata.get("solve_for")
        solve_for = (
            raw_solve_for.strip()
            if isinstance(raw_solve_for, str) and raw_solve_for.strip()
            else None
        )
        try:
            solve_data = self._parse_and_solve(
                raw_expression,
                confirm_only=confirm_only,
                solve_for=solve_for,
            )
        except (
            UnsafeExpressionError,
            ValueError,
            SyntaxError,
            TypeError,
            ZeroDivisionError,
            TimeoutError,
            NotImplementedError,
            tokenize.TokenError,
            sp.SympifyError,
        ) as exc:
            return UnifiedResult(
                domain=RecognitionDomain.EQUATION,
                entity=raw_expression,
                label=raw_expression,
                payload={
                    "raw_expression": raw_expression,
                    "parsed_expression": raw_expression,
                    "steps": [
                        {
                            "step": 1,
                            "title": "Parse expression",
                            "detail": "Extracted candidate expression from input.",
                            "math": raw_expression,
                        }
                    ],
                    "answer": None,
                    "error": str(exc),
                },
                confidence=min(parse_confidence, 0.35),
                data_source=source,
                tier_used="symbolic_sympy",
                unresolved=False,
                uncertainty=0.7,
                warnings=[*warnings, f"Symbolic solve fallback: {exc}"],
            )

        return UnifiedResult(
            domain=RecognitionDomain.EQUATION,
            entity=solve_data["parsed_expression"],
            label=solve_data["parsed_expression"],
            payload=solve_data,
            confidence=parse_confidence,
            data_source=source,
            tier_used=(
                "gemini_vision_plus_sympy"
                if source.source_type == "vision_llm+symbolic_solver"
                else "symbolic_sympy"
            ),
            unresolved=False,
            uncertainty=round(max(0.0, min(1.0, 1.0 - parse_confidence)), 4),
            warnings=warnings,
        )

    def _extract_expression(
        self, pipeline_input: PipelineInput
    ) -> tuple[str | None, float, list[str], SourceAttribution]:
        warnings: list[str] = []
        metadata = pipeline_input.context.metadata
        raw_image_b64 = metadata.get("image_base64")
        raw_mime = metadata.get("image_mime_type")
        has_valid_image = (
            isinstance(raw_image_b64, str)
            and bool(raw_image_b64.strip())
            and raw_mime in ("image/jpeg", "image/png", "image/webp")
        )
        is_user_edited = bool(metadata.get("user_edited"))
        text_ctx = pipeline_input.context.text_context

        # When an image is supplied and text was not manually edited by the user,
        # prefer vision parsing over OCR text_context (which may contain stray cursors
        # or flattened fractions).
        if has_valid_image and not is_user_edited:
            if self._parser_fn is not None:
                expr, conf = self._run_coro(self._parser_fn(pipeline_input))
                return (
                    expr.strip(),
                    float(conf),
                    warnings,
                    SourceAttribution(
                        source_name="custom_parser+sympy",
                        source_type="vision_llm+symbolic_solver",
                    ),
                )
            if self._gemini_client is not None:
                try:
                    expr, conf = self._run_coro(self._parse_with_gemini(pipeline_input))
                    return (
                        expr.strip(),
                        float(conf),
                        warnings,
                        SourceAttribution(
                            source_name="gemini+sympy",
                            source_type="vision_llm+symbolic_solver",
                        ),
                    )
                except GeminiClientError as exc:
                    warnings.append(f"Gemini parse failed: {exc.safe_message}")
                except (ValueError, TypeError, KeyError) as exc:
                    warnings.append(f"Gemini parse failed: {exc}")

        # 1. Explicit text context (e.g., user-edited expression or OCR fallback)
        if text_ctx and text_ctx.strip():
            return (
                text_ctx.strip(),
                0.95,
                warnings,
                SourceAttribution(
                    source_name="text_context+sympy",
                    source_type="text_input+symbolic_solver",
                ),
            )

        # 2. Optional metadata hint for direct equation strings in tests/callers
        meta_expr = metadata.get("expression")
        if isinstance(meta_expr, str) and meta_expr.strip():
            return (
                meta_expr.strip(),
                0.9,
                warnings,
                SourceAttribution(
                    source_name="metadata_expression+sympy",
                    source_type="metadata+symbolic_solver",
                ),
            )

        # 3. Custom async parser hook (useful for unit tests or downstream wiring)
        if self._parser_fn is not None:
            expr, conf = self._run_coro(self._parser_fn(pipeline_input))
            return (
                expr.strip(),
                float(conf),
                warnings,
                SourceAttribution(
                    source_name="custom_parser+sympy",
                    source_type="vision_llm+symbolic_solver",
                ),
            )

        # 4. Gemini client when configured
        if self._gemini_client is not None:
            try:
                expr, conf = self._run_coro(self._parse_with_gemini(pipeline_input))
                return (
                    expr.strip(),
                    float(conf),
                    warnings,
                    SourceAttribution(
                        source_name="gemini+sympy",
                        source_type="vision_llm+symbolic_solver",
                    ),
                )
            except GeminiClientError as exc:
                warnings.append(f"Gemini parse failed: {exc.safe_message}")
            except (ValueError, TypeError, KeyError) as exc:
                warnings.append(f"Gemini parse failed: {exc}")

        return (
            None,
            0.0,
            warnings,
            SourceAttribution(
                source_name="sympy",
                source_type="symbolic_solver",
            ),
        )

    async def _parse_with_gemini(
        self, pipeline_input: PipelineInput
    ) -> tuple[str, float]:
        assert self._gemini_client is not None
        from app.schemas.proxy import GeminiGenerateRequest

        ref = (
            pipeline_input.image_reference
            or pipeline_input.context.scene_image_reference
        )
        crop_refs = [c.reference for c in pipeline_input.crops] or [
            c.reference for c in pipeline_input.context.crops
        ]
        prompt = (
            "Extract the printed mathematical equation or expression from this input. "
            "Ignore blinking text cursors, carets (|), pointers, selection highlights, "
            "underlines, and surrounding screen or UI chrome. "
            f"Image reference: {ref or 'none'}. Crops: {crop_refs or 'none'}. "
            "Return JSON with 'expression' and 'confidence' (0.0 to 1.0)."
        )
        metadata = pipeline_input.context.metadata
        raw_image_b64 = metadata.get("image_base64")
        raw_mime = metadata.get("image_mime_type")
        has_valid_image = (
            isinstance(raw_image_b64, str)
            and bool(raw_image_b64.strip())
            and raw_mime in ("image/jpeg", "image/png", "image/webp")
        )
        req = GeminiGenerateRequest(
            prompt=prompt,
            system_instruction=(
                "You are a math expression parser for printed equations. "
                "Ignore any stray text cursors, carets, pointers, or UI chrome. "
                "Output only valid JSON matching the schema."
            ),
            image_base64=raw_image_b64 if has_valid_image else None,
            image_mime_type=raw_mime if has_valid_image else None,
            response_schema=EQUATION_EXTRACTION_SCHEMA,
            temperature=0.0,
        )
        resp = await self._gemini_client.generate(req)
        data = (
            resp.parsed_json
            if isinstance(resp.parsed_json, dict)
            else json.loads(resp.text)
        )
        return str(data["expression"]), float(data["confidence"])

    def _parse_and_solve(
        self,
        raw_expression: str,
        *,
        confirm_only: bool = False,
        solve_for: str | None = None,
    ) -> dict[str, Any]:
        normalized = _normalize_math_text(raw_expression)
        if "=" in normalized and ("," in normalized or ";" in normalized):
            for eq_text in re.split(r"[,;]", normalized):
                if eq_text.strip():
                    for side in eq_text.split("="):
                        if side.strip():
                            _validate_expression_complexity(side.strip())
        else:
            _validate_expression_complexity(normalized)
            if "=" in normalized:
                for side in normalized.split("="):
                    if side.strip():
                        _validate_expression_complexity(side.strip())
        return _run_solver_with_timeout(
            raw_expression,
            normalized,
            confirm_only=confirm_only,
            solve_for=solve_for,
        )

    @staticmethod
    def _run_coro(coro: Coroutine[Any, Any, _T]) -> _T:
        try:
            loop = asyncio.get_running_loop()
        except RuntimeError:
            loop = None

        if loop is not None and loop.is_running():
            # Fallback if called inside an already-running event loop
            with concurrent.futures.ThreadPoolExecutor(max_workers=1) as pool:
                return pool.submit(asyncio.run, coro).result()
        return asyncio.run(coro)
