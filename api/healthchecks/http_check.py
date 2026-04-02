import time
import requests
from models.metrics import HealthCheckResult


def check_http(name: str, config: dict) -> HealthCheckResult:
    url = config["url"]
    timeout = int(config.get("timeout", "10s").rstrip("s"))
    expected_status = config.get("expected_status", 200)
    headers = config.get("headers", {})

    start = time.monotonic()
    try:
        resp = requests.get(url, headers=headers, timeout=timeout)
        elapsed = int((time.monotonic() - start) * 1000)
        if resp.status_code == expected_status:
            return HealthCheckResult(name, "healthy", elapsed, resp.status_code, "OK")
        return HealthCheckResult(name, "unhealthy", elapsed, resp.status_code,
                                 f"Expected {expected_status}, got {resp.status_code}")
    except requests.Timeout:
        elapsed = int((time.monotonic() - start) * 1000)
        return HealthCheckResult(name, "unhealthy", elapsed, message="Timeout")
    except Exception as e:
        elapsed = int((time.monotonic() - start) * 1000)
        return HealthCheckResult(name, "unhealthy", elapsed, message=str(e))
