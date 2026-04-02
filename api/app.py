import os
import logging
import threading
import time
from datetime import datetime, timedelta

import psycopg2
import yaml
from flask import Flask, jsonify, request
from flask_cors import CORS

from healthchecks.http_check import check_http
from healthchecks.db_check import check_database
from healthchecks.custom_check import check_tcp, check_system_resources
from models.alerts import Alert, dispatch_alert

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
logger = logging.getLogger(__name__)

app = Flask(__name__)
CORS(app)

DB_URL = os.environ.get("DATABASE_URL", "postgresql://monitor:monitor123@db:5432/monitoring")
CONFIG_PATH = os.environ.get("HEALTHCHECKS_CONFIG", "/app/config/healthchecks.yml")
THRESHOLDS_PATH = os.environ.get("THRESHOLDS_CONFIG", "/app/config/thresholds.yml")


def get_db(retries=5, delay=5):
    for i in range(retries):
        try:
            return psycopg2.connect(DB_URL, connect_timeout=10)
        except psycopg2.OperationalError as e:
            if i == retries - 1:
                raise
            logger.warning(f"DB não disponível, tentativa {i+1}/{retries}: {e}")
            time.sleep(delay)


def load_config():
    with open(CONFIG_PATH) as f:
        return yaml.safe_load(f)


def load_thresholds():
    with open(THRESHOLDS_PATH) as f:
        return yaml.safe_load(f)["thresholds"]


def run_check(name: str, cfg: dict):
    check_type = cfg["type"]
    if check_type == "http":
        return check_http(name, cfg)
    elif check_type == "database":
        return check_database(name, cfg)
    elif check_type == "tcp":
        return check_tcp(name, cfg)
    return None


def save_result(result, conn):
    with conn.cursor() as cur:
        cur.execute("SELECT id FROM services WHERE name = %s", (result.service_name,))
        row = cur.fetchone()
        if not row:
            return
        service_id = row[0]
        cur.execute(
            "INSERT INTO health_checks (service_id, status, response_time_ms, message) VALUES (%s,%s,%s,%s)",
            (service_id, result.status, result.response_time_ms, result.message)
        )
        cur.execute(
            "UPDATE services SET last_status=%s, last_checked=%s WHERE id=%s",
            (result.status, datetime.utcnow(), service_id)
        )
        conn.commit()


def check_thresholds_and_alert(result):
    thresholds = load_thresholds()
    rt = thresholds.get("response_time", {})
    if result.response_time_ms:
        if result.response_time_ms >= rt.get("critical", 5000):
            alert = Alert(result.service_name, "critical",
                          f"Response time {result.response_time_ms}ms exceeds critical threshold")
            dispatch_alert(alert)
        elif result.response_time_ms >= rt.get("warning", 1000):
            alert = Alert(result.service_name, "warning",
                          f"Response time {result.response_time_ms}ms exceeds warning threshold")
            dispatch_alert(alert)
    if result.status == "unhealthy":
        alert = Alert(result.service_name, "critical", f"Service is unhealthy: {result.message}")
        dispatch_alert(alert)


def monitor_loop():
    time.sleep(10)  # aguarda banco inicializar
    while True:
        try:
            config = load_config()
            conn = get_db()
            for name, cfg in config["healthchecks"].items():
                result = run_check(name, cfg)
                if result:
                    save_result(result, conn)
                    check_thresholds_and_alert(result)
            conn.close()
        except Exception as e:
            logger.error(f"Monitor loop error: {e}")
        time.sleep(15)


# ── Routes ──────────────────────────────────────────────────────────────────

@app.route("/health")
def health():
    return jsonify({"status": "healthy", "timestamp": datetime.utcnow().isoformat()})


@app.route("/health/status")
def health_status():
    try:
        conn = get_db(retries=6, delay=5)
    except Exception:
        return jsonify({"overall": "unhealthy", "services": [], "error": "DB unavailable"}), 503
    with conn.cursor() as cur:
        cur.execute("""
            SELECT s.name, s.type, s.last_status, s.last_checked,
                   hc.response_time_ms
            FROM services s
            LEFT JOIN LATERAL (
                SELECT response_time_ms FROM health_checks
                WHERE service_id = s.id ORDER BY checked_at DESC LIMIT 1
            ) hc ON true
        """)
        rows = cur.fetchall()
    conn.close()
    services = [
        {"name": r[0], "type": r[1], "status": r[2] or "unknown",
         "last_checked": r[3].isoformat() if r[3] else None,
         "response_time_ms": r[4]}
        for r in rows
    ]
    overall = "healthy" if all(s["status"] in ("healthy", "unknown") for s in services) else "degraded"
    return jsonify({"overall": overall, "services": services})


@app.route("/metrics")
def metrics():
    hours = int(request.args.get("hours", 24))
    since = datetime.utcnow() - timedelta(hours=hours)
    try:
        conn = get_db(retries=1, delay=0)
    except Exception:
        return jsonify([]), 503
    with conn.cursor() as cur:
        cur.execute("""
            SELECT s.name, hc.status, hc.response_time_ms, hc.checked_at
            FROM health_checks hc
            JOIN services s ON s.id = hc.service_id
            WHERE hc.checked_at >= %s
            ORDER BY hc.checked_at DESC
        """, (since,))
        rows = cur.fetchall()
    conn.close()
    data = [{"service": r[0], "status": r[1], "response_time_ms": r[2],
             "checked_at": r[3].isoformat()} for r in rows]
    return jsonify(data)


@app.route("/metrics/uptime")
def uptime_metrics():
    hours = int(request.args.get("hours", 24))
    since = datetime.utcnow() - timedelta(hours=hours)
    try:
        conn = get_db(retries=1, delay=0)
    except Exception:
        return jsonify([]), 503
    with conn.cursor() as cur:
        cur.execute("""
            SELECT s.name,
                   COUNT(*) AS total,
                   SUM(CASE WHEN hc.status = 'healthy' THEN 1 ELSE 0 END) AS healthy_count
            FROM health_checks hc
            JOIN services s ON s.id = hc.service_id
            WHERE hc.checked_at >= %s
            GROUP BY s.name
        """, (since,))
        rows = cur.fetchall()
    conn.close()
    result = [{"service": r[0],
               "uptime_percent": round(r[2] / r[1] * 100, 2) if r[1] else 0}
              for r in rows]
    return jsonify(result)


@app.route("/alerts")
def get_alerts():
    try:
        conn = get_db(retries=1, delay=0)
    except Exception:
        return jsonify([]), 503
    with conn.cursor() as cur:
        cur.execute("""
            SELECT s.name, a.severity, a.message, a.resolved, a.created_at
            FROM alerts a JOIN services s ON s.id = a.service_id
            ORDER BY a.created_at DESC LIMIT 50
        """)
        rows = cur.fetchall()
    conn.close()
    data = [{"service": r[0], "severity": r[1], "message": r[2],
             "resolved": r[3], "created_at": r[4].isoformat()} for r in rows]
    return jsonify(data)


@app.route("/system")
def system_metrics():
    result = check_system_resources()
    return jsonify({"status": result.status, "message": result.message,
                    "timestamp": result.checked_at.isoformat()})


if __name__ == "__main__":
    t = threading.Thread(target=monitor_loop, daemon=True)
    t.start()
    app.run(host="0.0.0.0", port=5000)
