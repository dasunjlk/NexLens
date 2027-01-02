from __future__ import annotations

import json
import logging
from collections import deque
from dataclasses import asdict, dataclass
from typing import Any

logger = logging.getLogger("nexlens.cost_tracking")

# Price per 1,000,000 tokens in USD: (input_rate, output_rate)
DEFAULT_MODEL_PRICING_PER_1M: dict[str, tuple[float, float]] = {
    "gemini-2.5-flash": (0.15, 0.60),
    "gemini-2.5-flash-lite": (0.075, 0.30),
    "gemini-2.5-pro": (1.25, 10.00),
}


@dataclass(frozen=True)
class UsageRecord:
    request_id: str
    method: str
    path: str
    status_code: int
    latency_ms: float
    model: str | None = None
    prompt_tokens: int = 0
    completion_tokens: int = 0
    total_tokens: int = 0
    estimated_cost_usd: float = 0.0
    outcome: str = "ok"

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)


def estimate_cost_usd(
    model: str | None,
    prompt_tokens: int,
    completion_tokens: int,
    pricing_per_1m: dict[str, tuple[float, float]] | None = None,
) -> float:
    if not model:
        return 0.0
    table = (
        pricing_per_1m if pricing_per_1m is not None else DEFAULT_MODEL_PRICING_PER_1M
    )
    rates = table.get(model)
    if rates is None:
        return 0.0
    input_rate, output_rate = rates
    prompt_cost = (max(0, prompt_tokens) / 1_000_000) * input_rate
    completion_cost = (max(0, completion_tokens) / 1_000_000) * output_rate
    return round(prompt_cost + completion_cost, 8)


class CostTracker:
    def __init__(
        self,
        max_records: int = 1000,
        pricing_per_1m: dict[str, tuple[float, float]] | None = None,
    ) -> None:
        self._records: deque[UsageRecord] = deque(maxlen=max_records)
        self._pricing_per_1m = (
            dict(pricing_per_1m)
            if pricing_per_1m is not None
            else dict(DEFAULT_MODEL_PRICING_PER_1M)
        )

    def record(
        self,
        *,
        request_id: str,
        method: str,
        path: str,
        status_code: int,
        latency_ms: float,
        model: str | None = None,
        prompt_tokens: int = 0,
        completion_tokens: int = 0,
        total_tokens: int | None = None,
        estimated_cost_usd: float | None = None,
    ) -> UsageRecord:
        safe_prompt = max(0, int(prompt_tokens))
        safe_completion = max(0, int(completion_tokens))
        safe_total = (
            max(0, int(total_tokens))
            if total_tokens is not None
            else safe_prompt + safe_completion
        )
        cost = (
            estimated_cost_usd
            if estimated_cost_usd is not None
            else estimate_cost_usd(
                model=model,
                prompt_tokens=safe_prompt,
                completion_tokens=safe_completion,
                pricing_per_1m=self._pricing_per_1m,
            )
        )
        entry = UsageRecord(
            request_id=request_id,
            method=method,
            path=path,
            status_code=status_code,
            latency_ms=round(max(0.0, latency_ms), 3),
            model=model,
            prompt_tokens=safe_prompt,
            completion_tokens=safe_completion,
            total_tokens=safe_total,
            estimated_cost_usd=cost,
            outcome="ok" if 200 <= status_code < 400 else "error",
        )
        self._records.append(entry)
        logger.info(json.dumps(entry.to_dict(), sort_keys=True))
        return entry

    def recent(self, limit: int | None = None) -> list[UsageRecord]:
        items = list(self._records)
        if limit is None:
            return items
        return items[-max(0, limit) :]

    def total_estimated_cost_usd(self) -> float:
        return round(sum(r.estimated_cost_usd for r in self._records), 8)
