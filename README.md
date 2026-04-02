# TF05 - Sistema de Monitoramento e Automação

## Aluno

- **Nome:** Bruno Pereira dos Santos
- **RA:** 6324550
- **Curso:** Análise e Desenvolvimento de Sistemas — UniFAAT

## Funcionalidades

- Healthchecks inteligentes: HTTP, TCP, Database e recursos do sistema
- Dashboard de monitoramento em tempo real (atualização a cada 15s)
- Sistema de alertas via webhook e e-mail com cooldown configurável
- Automação completa de deploy com zero downtime
- Rollback automático em caso de falha pós-deploy
- Backup automático antes de cada deploy
- Scripts de manutenção: limpeza, relatórios e monitoramento contínuo

## Estrutura

```
TF05/
├── docker-compose.yml
├── config/
│   ├── healthchecks.yml   # Configuração dos checks por serviço
│   ├── alerts.yml         # Webhook e e-mail
│   └── thresholds.yml     # Limites de warning/critical
├── api/
│   ├── app.py             # Flask API + monitor loop em background
│   ├── healthchecks/      # http_check, db_check, custom_check
│   └── models/            # metrics, alerts
├── dashboard/
│   ├── index.html
│   ├── js/                # dashboard.js, charts.js
│   └── css/
├── database/
│   └── init.sql           # Schema + dados iniciais
├── scripts/
│   ├── build.sh
│   ├── deploy.sh
│   ├── rollback.sh
│   ├── backup.sh
│   ├── cleanup.sh
│   └── health-monitor.sh
└── docs/
    ├── automation.md
    ├── healthchecks.md
    └── maintenance.md
```

## Como Executar

### Pré-requisitos

- Docker e Docker Compose
- Bash (Linux/macOS ou WSL no Windows)

### Execução completa

```bash
git clone [URL_DO_SEU_REPO]
cd TF05

# Build automatizado
./scripts/build.sh

# Deploy automatizado (inclui backup automático)
./scripts/deploy.sh

# Acessar dashboard
open http://localhost:3000
```

### Subir apenas com Docker Compose

```bash
docker-compose up -d
```

## Endpoints

| Endpoint                               | Descrição                         |
| -------------------------------------- | --------------------------------- |
| `http://localhost:3000`                | Dashboard de monitoramento        |
| `http://localhost:5000/health`         | Health da própria API             |
| `http://localhost:5000/health/status`  | Status de todos os serviços       |
| `http://localhost:5000/metrics`        | Histórico de checks (últimas 24h) |
| `http://localhost:5000/metrics/uptime` | Uptime por serviço                |
| `http://localhost:5000/alerts`         | Alertas recentes                  |
| `http://localhost:5000/system`         | Métricas de recursos do host      |

## Scripts Disponíveis

```bash
./scripts/build.sh                      # Build com validação
./scripts/deploy.sh                     # Deploy zero downtime
./scripts/rollback.sh [backup_dir]      # Rollback para versão anterior
./scripts/backup.sh [backup_dir]        # Backup manual
./scripts/cleanup.sh                    # Limpeza de recursos
./scripts/health-monitor.sh --check-all # Verificação rápida
./scripts/health-monitor.sh --report    # Relatório completo
./scripts/health-monitor.sh --watch     # Monitoramento contínuo
```

## Configuração

Edite os arquivos em `config/` para ajustar:

- **healthchecks.yml** — URLs, intervalos, timeouts e retries por serviço
- **alerts.yml** — credenciais SMTP e URL do webhook Slack
- **thresholds.yml** — limites de warning/critical para response time, uptime, CPU, memória e disco

---

> Desenvolvido para TF05 — Implementação de Software — UniFAAT 2026.1
