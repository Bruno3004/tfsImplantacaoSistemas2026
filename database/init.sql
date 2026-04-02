CREATE TABLE IF NOT EXISTS services (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) UNIQUE NOT NULL,
    type VARCHAR(50) NOT NULL,
    url VARCHAR(255),
    last_status VARCHAR(20) DEFAULT 'unknown',
    last_checked TIMESTAMP,
    uptime_percent FLOAT DEFAULT 100.0,
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS health_checks (
    id SERIAL PRIMARY KEY,
    service_id INTEGER REFERENCES services(id),
    status VARCHAR(20) NOT NULL,
    response_time_ms INTEGER,
    status_code INTEGER,
    message TEXT,
    checked_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS alerts (
    id SERIAL PRIMARY KEY,
    service_id INTEGER REFERENCES services(id),
    severity VARCHAR(20) NOT NULL,
    message TEXT NOT NULL,
    resolved BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT NOW(),
    resolved_at TIMESTAMP
);

CREATE TABLE IF NOT EXISTS metrics (
    id SERIAL PRIMARY KEY,
    service_id INTEGER REFERENCES services(id),
    metric_name VARCHAR(100) NOT NULL,
    metric_value FLOAT NOT NULL,
    recorded_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_health_checks_service_time ON health_checks(service_id, checked_at DESC);
CREATE INDEX idx_alerts_service_resolved ON alerts(service_id, resolved);
CREATE INDEX idx_metrics_service_time ON metrics(service_id, recorded_at DESC);

INSERT INTO services (name, type, url) VALUES
    ('web-frontend', 'http', 'http://dashboard:80/health'),
    ('api-backend', 'http', 'http://api:5000/health'),
    ('database', 'database', 'postgresql://monitor:monitor123@db:5432/monitoring'),
    ('redis-cache', 'tcp', 'redis:6379')
ON CONFLICT (name) DO NOTHING;
