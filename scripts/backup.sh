#!/bin/bash
# backup.sh — Backup de banco de dados e configurações
set -euo pipefail

BACKUP_DIR="${1:-backups/$(date +%Y%m%d_%H%M%S)}"
LOG="logs/backup_$(date +%Y%m%d_%H%M%S).log"
mkdir -p logs "$BACKUP_DIR"

log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG"; }

log "=== Iniciando backup em $BACKUP_DIR ==="

# 1. Dump do banco de dados
log "Fazendo dump do banco de dados..."
docker-compose exec -T db pg_dump -U monitor monitoring 2>/dev/null \
    | gzip > "$BACKUP_DIR/db.sql.gz" \
    && log "Dump OK: $BACKUP_DIR/db.sql.gz" \
    || log "AVISO: banco não disponível, pulando dump"

# 2. Backup das configurações
log "Copiando configurações..."
cp -r config "$BACKUP_DIR/config"

# 3. Registrar metadados
echo "{\"timestamp\":\"$(date -u +%Y-%m-%dT%H:%M:%SZ)\",\"dir\":\"$BACKUP_DIR\"}" \
    > "$BACKUP_DIR/metadata.json"

# 4. Remover backups com mais de 7 dias
log "Removendo backups antigos (>7 dias)..."
find backups -maxdepth 1 -type d -mtime +7 -exec rm -rf {} + 2>/dev/null || true

log "=== Backup concluído: $BACKUP_DIR ==="
