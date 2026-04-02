#!/bin/bash
# rollback.sh — Restaura o ambiente a partir de um backup
set -euo pipefail

BACKUP_DIR="${1:-}"
LOG="logs/rollback_$(date +%Y%m%d_%H%M%S).log"
mkdir -p logs

log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG"; }

if [ -z "$BACKUP_DIR" ]; then
    # Usar o backup mais recente se não especificado
    BACKUP_DIR=$(ls -td backups/*/ 2>/dev/null | head -1)
    [ -z "$BACKUP_DIR" ] && { log "ERRO: nenhum backup encontrado"; exit 1; }
fi

[ -d "$BACKUP_DIR" ] || { log "ERRO: diretório de backup não encontrado: $BACKUP_DIR"; exit 1; }

log "=== Iniciando rollback a partir de $BACKUP_DIR ==="

# 1. Parar containers atuais
log "Parando containers..."
docker-compose down 2>&1 | tee -a "$LOG"

# 2. Restaurar banco de dados
if [ -f "$BACKUP_DIR/db.sql.gz" ]; then
    log "Restaurando banco de dados..."
    docker-compose up -d db
    sleep 10
    gunzip -c "$BACKUP_DIR/db.sql.gz" | \
        docker-compose exec -T db psql -U monitor -d monitoring 2>&1 | tee -a "$LOG"
    log "Banco restaurado."
fi

# 3. Restaurar configurações
if [ -d "$BACKUP_DIR/config" ]; then
    log "Restaurando configurações..."
    cp -r "$BACKUP_DIR/config/." config/
fi

# 4. Subir ambiente
log "Reiniciando serviços..."
docker-compose up -d 2>&1 | tee -a "$LOG"

sleep 15
log "Verificando saúde após rollback..."
bash scripts/health-monitor.sh --check-all 2>&1 | tee -a "$LOG" \
    && log "=== Rollback concluído com sucesso! ===" \
    || log "AVISO: serviços ainda degradados após rollback."
