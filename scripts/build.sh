#!/bin/bash
# build.sh — Build automatizado com validação de ambiente e imagens
set -euo pipefail

LOG="logs/build_$(date +%Y%m%d_%H%M%S).log"
mkdir -p logs

log() { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG"; }

log "=== Iniciando build automatizado ==="

# 1. Validar dependências
for cmd in docker docker-compose; do
    command -v "$cmd" &>/dev/null || { log "ERRO: $cmd não encontrado"; exit 1; }
done
log "Dependências OK"

# 2. Validar arquivos de configuração
for f in config/healthchecks.yml config/alerts.yml config/thresholds.yml; do
    [ -f "$f" ] || { log "ERRO: $f não encontrado"; exit 1; }
done
log "Configurações OK"

# 3. Build das imagens sem cache
log "Construindo imagens Docker..."
docker-compose build --no-cache 2>&1 | tee -a "$LOG"

# 4. Validar imagens criadas
for img in tf05-api tf05-dashboard; do
    docker image inspect "$img" &>/dev/null && log "Imagem $img OK" \
        || log "AVISO: imagem $img não encontrada (nome pode variar)"
done

log "=== Build concluído com sucesso! Log: $LOG ==="
