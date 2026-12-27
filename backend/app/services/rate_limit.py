import threading
import time
from collections import deque
from collections.abc import Callable


class SlidingWindowRateLimiter:
    """Thread-safe per-user sliding-window rate limiter.

    Limitation: state is stored in-memory per process, so counters reset on
    Cloud Run cold starts and are not shared across multiple worker processes or
    instances. Distributed rate limiting is tracked for SP04 T058.
    """

    def __init__(
        self,
        requests_per_window: int,
        window_seconds: float = 60.0,
        clock: Callable[[], float] = time.monotonic,
        cleanup_interval_seconds: float | None = None,
    ) -> None:
        if requests_per_window < 1:
            raise ValueError("requests_per_window must be positive")
        if window_seconds <= 0:
            raise ValueError("window_seconds must be positive")
        if cleanup_interval_seconds is not None and cleanup_interval_seconds <= 0:
            raise ValueError("cleanup_interval_seconds must be positive")

        self._requests_per_window = requests_per_window
        self._window_seconds = window_seconds
        self._clock = clock
        self._cleanup_interval_seconds = (
            window_seconds
            if cleanup_interval_seconds is None
            else cleanup_interval_seconds
        )
        self._requests: dict[str, deque[float]] = {}
        self._last_cleanup = self._clock()
        self._lock = threading.Lock()

    def _prune_stale_entries(self, now: float, cutoff: float) -> None:
        stale_users = [
            uid
            for uid, timestamps in self._requests.items()
            if not timestamps or timestamps[-1] <= cutoff
        ]
        for uid in stale_users:
            del self._requests[uid]
        self._last_cleanup = now

    def try_acquire(self, user_id: str) -> float | None:
        if not user_id or not user_id.strip():
            raise ValueError("user_id must not be empty")

        now = self._clock()
        with self._lock:
            cutoff = now - self._window_seconds
            if now - self._last_cleanup >= self._cleanup_interval_seconds:
                self._prune_stale_entries(now, cutoff)

            timestamps = self._requests.get(user_id)
            if timestamps is not None:
                while timestamps and timestamps[0] <= cutoff:
                    timestamps.popleft()
                if not timestamps:
                    del self._requests[user_id]
                    timestamps = None

            if timestamps is not None and len(timestamps) >= self._requests_per_window:
                return max(0.0, self._window_seconds - (now - timestamps[0]))

            if timestamps is None:
                timestamps = deque()
                self._requests[user_id] = timestamps
            timestamps.append(now)
            return None
