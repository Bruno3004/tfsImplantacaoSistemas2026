#!/bin/bash
# deploy.sh — Deploy com zero downtime e rollback automático em caso de falha
set -euo pipefail

BACKUP_DIR="backups/$(date +%Y%m%d_%H%M%S)"
LOG="logs/deploy_$(date +%Y%m%d_%H%M%S).log"
mkdir -p logs

log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG"; }

log "=== Iniciando deploy ==="

# 1. Backup (só se o banco já estiver rodando)
if docker-compose ps db 2>/dev/null | grep -q "running\|Up"; then
    log "Criando backup em $BACKUP_DIR..."
    bash scripts/backup.sh "$BACKUP_DIR" 2>&1 | tee -a "$LOG"
    BACKUP_AVAILABLE=true
else
    log "AVISO: banco não está rodando, pulando backup."
    BACKUP_AVAILABLE=false
fi

# 2. Build das novas imagens
log "Construindo novas imagens..."
docker-compose build 2>&1 | tee -a "$LOG"

# 3. Subir todos os serviços
log "Subindo serviços..."
docker-compose up -d 2>&1 | tee -a "$LOG"

# 4. Aguardar inicialização da API (até 90s)
log "Aguardando API ficar disponível..."
for i in $(seq 1 18); do
    curl -sf "http://localhost:5000/health" &>/dev/null && break
    log "  Tentativa $i/18..."
    sleep 5
done

# 5. Verificar saúde pós-deploy
log "Verificando saúde pós-deploy..."
if bash scripts/health-monitor.sh --check-all 2>&1 | tee -a "$LOG"; then
    log "=== Deploy concluído com sucesso! ==="
else
    log "ERRO: serviços não saudáveis após deploy."
    if [ "$BACKUP_AVAILABLE" = true ]; then
        log "Executando rollback..."
        bash scripts/rollback.sh "$BACKUP_DIR" 2>&1 | tee -a "$LOG"
    else
        log "Sem backup disponível para rollback. Verifique os containers manualmente."
        docker-compose logs --tail=50 api 2>&1 | tee -a "$LOG"
    fi
    exit 1
fi
