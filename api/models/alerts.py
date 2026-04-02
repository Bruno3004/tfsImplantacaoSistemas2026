import os
import json
import smtplib
import logging
from dataclasses import dataclass
from datetime import datetime
from email.mime.text import MIMEText
from typing import Optional

import requests
import yaml

logger = logging.getLogger(__name__)


@dataclass
class Alert:
    service_name: str
    severity: str  # warning, critical
    message: str
    resolved: bool = False
    created_at: datetime = None
    resolved_at: Optional[datetime] = None

    def __post_init__(self):
        if self.created_at is None:
            self.created_at = datetime.utcnow()


def load_alert_config() -> dict:
    config_path = os.environ.get("ALERTS_CONFIG", "/app/config/alerts.yml")
    with open(config_path) as f:
        return yaml.safe_load(f)


def send_webhook(alert: Alert, config: dict):
    url = config["alerts"]["webhook"]["url"]
    payload = {
        "text": f"🚨 Alert: {alert.service_name} is {alert.severity} - {alert.message}"
    }
    try:
        requests.post(url, json=payload, timeout=5)
    except Exception as e:
        logger.error(f"Webhook failed: {e}")


def send_email(alert: Alert, config: dict):
    cfg = config["alerts"]["email"]
    msg = MIMEText(f"Service: {alert.service_name}\nSeverity: {alert.severity}\nMessage: {alert.message}")
    msg["Subject"] = f"[{alert.severity.upper()}] {alert.service_name} alert"
    msg["From"] = cfg["username"]
    msg["To"] = ", ".join(cfg["recipients"])
    try:
        with smtplib.SMTP(cfg["smtp_server"], cfg["smtp_port"]) as server:
            server.starttls()
            server.login(cfg["username"], cfg["password"])
            server.send_message(msg)
    except Exception as e:
        logger.error(f"Email failed: {e}")


def dispatch_alert(alert: Alert):
    config = load_alert_config()
    if config["alerts"]["webhook"]["enabled"]:
        send_webhook(alert, config)
    if config["alerts"]["email"]["enabled"]:
        send_email(alert, config)
