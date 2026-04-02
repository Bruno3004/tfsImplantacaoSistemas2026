import time
import psycopg2
from models.metrics import HealthCheckResult


def check_database(name: str, config: dict) -> HealthCheckResult:
    conn_str = config["connection"]
    query = config.get("query", "SELECT 1")
    timeout = int(config.get("timeout", "30s").rstrip("s"))

    start = time.monotonic()
    conn = None
    try:
        conn = psycopg2.connect(conn_str, connect_timeout=timeout)
        cur = conn.cursor()
        cur.execute(query)
        cur.fetchone()
        elapsed = int((time.monotonic() - start) * 1000)
        return HealthCheckResult(name, "healthy", elapsed, message="Query OK")
    except Exception as e:
        elapsed = int((time.monotonic() - start) * 1000)
        return HealthCheckResult(name, "unhealthy", elapsed, message=str(e))
    finally:
        if conn:
            conn.close()
