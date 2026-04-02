-- Migration: add uptime tracking per service
ALTER TABLE services ADD COLUMN IF NOT EXISTS last_status VARCHAR(20) DEFAULT 'unknown';
ALTER TABLE services ADD COLUMN IF NOT EXISTS last_checked TIMESTAMP;
ALTER TABLE services ADD COLUMN IF NOT EXISTS uptime_percent FLOAT DEFAULT 100.0;
