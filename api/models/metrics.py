from dataclasses import dataclass, field
from datetime import datetime
from typing import Optional


@dataclass
class HealthCheckResult:
    service_name: str
    status: str  # healthy, degraded, unhealthy
    response_time_ms: Optional[int] = None
    status_code: Optional[int] = None
    message: str = ""
    checked_at: datetime = field(default_factory=datetime.utcnow)


@dataclass
class ServiceMetric:
    service_name: str
    metric_name: str
    metric_value: float
    recorded_at: datetime = field(default_factory=datetime.utcnow)
