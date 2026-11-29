import threading
import time
from collections import defaultdict, deque
from collections.abc import Callable


class SlidingWindowRateLimiter:
    def __init__(
        self,
        requests_per_window: int,
        window_seconds: float = 60.0,
        clock: Callable[[], float] = time.monotonic,
    ) -> None:
        if requests_per_window < 1:
            raise ValueError("requests_per_window must be positive")
        if window_seconds <= 0:
            raise ValueError("window_seconds must be positive")

        self._requests_per_window = requests_per_window
        self._window_seconds = window_seconds
        self._clock = clock
        self._requests: dict[str, deque[float]] = defaultdict(deque)
        self._lock = threading.Lock()

    def try_acquire(self, user_id: str) -> float | None:
        if not user_id or not user_id.strip():
            raise ValueError("user_id must not be empty")

        now = self._clock()
        with self._lock:
            timestamps = self._requests[user_id]
            cutoff = now - self._window_seconds
            while timestamps and timestamps[0] <= cutoff:
                timestamps.popleft()

            if len(timestamps) >= self._requests_per_window:
                return max(0.0, self._window_seconds - (now - timestamps[0]))

            timestamps.append(now)
            return None
