import json
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.schemas.contracts import (
    RecognitionDomain,
    RouterCandidate,
    RouterOutput,
    RouterStrategy,
)
from app.services.uncertainty_policy import (
    RoutingAction,
    UncertaintyPolicy,
    UncertaintyPolicyConfig,
)

FIXTURE_PATH = (
    Path(__file__).resolve().parent / "fixtures" / "uncertainty_policy_cases.json"
)


@pytest.mark.parametrize(
    "case_name",
    [
        "auto_dispatch_clear",
        "ask_user_below_threshold",
        "ask_user_ambiguous_margin",
        "general_description_no_candidates",
    ],
)
def test_uncertainty_policy_matches_fixtures(case_name: str) -> None:
    cases = json.loads(FIXTURE_PATH.read_text(encoding="utf-8"))
    case = cases[case_name]

    policy = UncertaintyPolicy(
        config=UncertaintyPolicyConfig(
            default_threshold=case["threshold"],
            min_margin=case["min_margin"],
        )
    )
    router_output = RouterOutput(
        strategy=RouterStrategy(case["strategy"]),
        threshold=case["threshold"],
        candidates=[RouterCandidate.model_validate(c) for c in case["candidates"]],
        latency_ms=14.2,
    )

    decision = policy.evaluate(router_output, cost_usd=0.0002)

    assert decision.action.value == case["expected_action"]
    assert decision.router_output.unresolved is case["expected_unresolved"]
    assert [d.value for d in decision.router_output.selected_domains] == case[
        "expected_selected_domains"
    ]
    assert [c.domain.value for c in decision.prompt_candidates] == case[
        "expected_prompt_domains"
    ]
    assert decision.reason == case["expected_reason"]
    assert decision.log.overridden is False
    assert decision.log.cost_usd == 0.0002


def test_uncertainty_policy_resolves_per_strategy_thresholds() -> None:
    policy = UncertaintyPolicy(
        config=UncertaintyPolicyConfig(
            default_threshold=0.5,
            strategy_thresholds={
                RouterStrategy.DETERMINISTIC_PREFILTER: 0.8,
                RouterStrategy.VISION_CLASSIFIER: 0.65,
            },
        )
    )

    assert policy.resolve_threshold(RouterStrategy.DETERMINISTIC_PREFILTER) == 0.8
    assert policy.resolve_threshold(RouterStrategy.VISION_CLASSIFIER) == 0.65
    assert policy.resolve_threshold(RouterStrategy.MODEL_CASCADE) == 0.5
    assert (
        policy.resolve_threshold(
            RouterStrategy.VISION_CLASSIFIER, explicit_threshold=0.9
        )
        == 0.9
    )


def test_uncertainty_policy_caps_prompt_candidates_and_records_override() -> None:
    policy = UncertaintyPolicy(
        config=UncertaintyPolicyConfig(
            default_threshold=0.7,
            max_prompt_candidates=2,
        )
    )
    router_output = RouterOutput(
        strategy=RouterStrategy.VISION_CLASSIFIER,
        candidates=[
            RouterCandidate(domain=RecognitionDomain.TEXT, confidence=0.55),
            RouterCandidate(domain=RecognitionDomain.EQUATION, confidence=0.45),
            RouterCandidate(domain=RecognitionDomain.PREPARED_FOOD, confidence=0.30),
        ],
    )

    ask_decision = policy.evaluate(router_output)
    assert ask_decision.action == RoutingAction.ASK_USER
    assert [c.domain for c in ask_decision.prompt_candidates] == [
        RecognitionDomain.TEXT,
        RecognitionDomain.EQUATION,
    ]

    override_decision = policy.apply_manual_override(
        RecognitionDomain.EQUATION, latency_ms=5.0
    )
    assert override_decision.action == RoutingAction.AUTO_DISPATCH
    assert override_decision.router_output.strategy == RouterStrategy.MANUAL_OVERRIDE
    assert override_decision.router_output.selected_domains == [
        RecognitionDomain.EQUATION
    ]
    assert override_decision.router_output.unresolved is False
    assert override_decision.log.overridden is True
