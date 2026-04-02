#!/bin/bash
# cleanup.sh — Limpeza de logs antigos, imagens Docker não utilizadas e dados históricos
set -euo pipefail

LOG="logs/cleanup_$(date +%Y%m%d_%H%M%S).log"
mkdir -p logs

log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG"; }

log "=== Iniciando limpeza de recursos ==="

# 1. Remover logs com mais de 30 dias
log "Removendo logs antigos..."
find logs -name "*.log" -mtime +30 -delete 2>/dev/null && log "Logs antigos removidos." || true

# 2. Remover backups com mais de 7 dias
log "Removendo backups antigos..."
find backups -maxdepth 1 -type d -mtime +7 -exec rm -rf {} + 2>/dev/null && log "Backups antigos removidos." || true

# 3. Remover imagens Docker não utilizadas
log "Removendo imagens Docker não utilizadas..."
docker image prune -f 2>&1 | tee -a "$LOG"

# 4. Remover volumes Docker órfãos
log "Removendo volumes Docker órfãos..."
docker volume prune -f 2>&1 | tee -a "$LOG"

# 5. Limpar registros de health_checks com mais de 30 dias no banco
log "Limpando histórico antigo no banco de dados..."
docker-compose exec -T db psql -U monitor -d monitoring -c \
    "DELETE FROM health_checks WHERE checked_at < NOW() - INTERVAL '30 days';" \
    2>&1 | tee -a "$LOG" || log "AVISO: banco não disponível, pulando limpeza SQL"

log "=== Limpeza concluída! ==="
