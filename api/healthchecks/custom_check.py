import time
import socket
import psutil
from models.metrics import HealthCheckResult


def check_tcp(name: str, config: dict) -> HealthCheckResult:
    host = config["host"]
    port = int(config["port"])
    timeout = int(config.get("timeout", "5s").rstrip("s"))

    start = time.monotonic()
    try:
        with socket.create_connection((host, port), timeout=timeout):
            elapsed = int((time.monotonic() - start) * 1000)
            return HealthCheckResult(name, "healthy", elapsed, message="TCP OK")
    except Exception as e:
        elapsed = int((time.monotonic() - start) * 1000)
        return HealthCheckResult(name, "unhealthy", elapsed, message=str(e))


def check_system_resources(name: str = "system") -> HealthCheckResult:
    """Custom check: verifica CPU, memória e disco do host."""
    cpu = psutil.cpu_percent(interval=1)
    mem = psutil.virtual_memory().percent
    disk = psutil.disk_usage("/").percent

    if cpu > 90 or mem > 95 or disk > 90:
        status = "unhealthy"
    elif cpu > 70 or mem > 80 or disk > 75:
        status = "degraded"
    else:
        status = "healthy"

    msg = f"CPU:{cpu}% MEM:{mem}% DISK:{disk}%"
    return HealthCheckResult(name, status, message=msg)
