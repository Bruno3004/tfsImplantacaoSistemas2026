#!/bin/bash
# health-monitor.sh — Monitoramento manual, relatórios e teste de alertas
set -euo pipefail

API_URL="${API_URL:-http://localhost:5000}"
LOG="logs/health_$(date +%Y%m%d_%H%M%S).log"
mkdir -p logs

log()  { echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG"; }
ok()   { echo -e "\e[32m✔ $*\e[0m" | tee -a "$LOG"; }
fail() { echo -e "\e[31m✘ $*\e[0m" | tee -a "$LOG"; }
warn() { echo -e "\e[33m⚠ $*\e[0m" | tee -a "$LOG"; }

wait_for_api() {
    local retries=${1:-12}
    local i=0
    while [ $i -lt $retries ]; do
        curl -sf "$API_URL/health" &>/dev/null && return 0
        i=$((i+1))
        log "Aguardando API... ($i/$retries)"
        sleep 5
    done
    return 1
}

check_all() {
    log "Verificando saúde de todos os serviços..."
    if ! wait_for_api; then
        fail "API indisponível após 60s em $API_URL"
        return 1
    fi
    # Aguarda /health/status retornar 200 (banco pode ainda estar inicializando)
    local status_retries=12
    local i=0
    while [ $i -lt $status_retries ]; do
        RESPONSE=$(curl -sf "$API_URL/health/status") && break
        i=$((i+1))
        log "  Aguardando banco ficar pronto... ($i/$status_retries)"
        sleep 5
    done
    [ -z "${RESPONSE:-}" ] && { fail "Falha ao obter status após 60s"; return 1; }
    OVERALL=$(echo "$RESPONSE" | python3 -c "import sys,json; d=json.load(sys.stdin); print(d['overall'])")
    echo "$RESPONSE" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for s in d['services']:
    rt = str(s['response_time_ms']) + 'ms' if s['response_time_ms'] else 'N/A'
    print(f\"  {s['name']:25} {s['status']:12} {rt}\")
"
    [ "$OVERALL" = "healthy" ] && ok "Status geral: HEALTHY" || { fail "Status geral: $OVERALL"; return 1; }
}

report() {
    log "=== Relatório de Saúde ==="
    check_all
    log "--- Uptime (últimas 24h) ---"
    curl -sf "$API_URL/metrics/uptime" | python3 -c "
import sys, json
for u in json.load(sys.stdin):
    bar = '█' * int(u['uptime_percent'] / 5)
    print(f\"  {u['service']:25} {u['uptime_percent']:6.2f}%  {bar}\")
" | tee -a "$LOG"
    log "--- Alertas recentes ---"
    curl -sf "$API_URL/alerts" | python3 -c "
import sys, json
alerts = json.load(sys.stdin)[:5]
if not alerts: print('  Nenhum alerta.')
for a in alerts:
    print(f\"  [{a['severity'].upper()}] {a['service']}: {a['message']}\")
" | tee -a "$LOG"
    log "=== Fim do relatório ==="
}

watch_mode() {
    log "Modo watch ativado (Ctrl+C para sair)..."
    while true; do
        clear
        check_all
        echo ""
        echo "Próxima atualização em 15s..."
        sleep 15
    done
}

test_alerts() {
    log "Testando sistema de alertas..."
    curl -sf -X POST "$API_URL/alerts/test" \
        -H "Content-Type: application/json" \
        -d '{"service":"test","severity":"warning","message":"Teste de alerta"}' \
        && ok "Alerta de teste enviado" || warn "Endpoint de teste não disponível"
}

case "${1:-}" in
    --check-all)   check_all ;;
    --report)      report ;;
    --watch)       watch_mode ;;
    --test-alerts) test_alerts ;;
    --pre-deploy)  log "Health check pré-deploy..."; check_all ;;
    *)
        echo "Uso: $0 [--check-all | --report | --watch | --test-alerts | --pre-deploy]"
        exit 1
        ;;
esac
