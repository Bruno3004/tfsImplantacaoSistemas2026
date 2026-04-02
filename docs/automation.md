# Automação de Build e Deploy

## Scripts disponíveis

| Script | Descrição |
|---|---|
| `build.sh` | Valida ambiente, constrói imagens Docker |
| `deploy.sh` | Deploy com zero downtime + rollback automático |
| `rollback.sh` | Restaura versão anterior a partir de backup |
| `backup.sh` | Dump do banco + cópia das configurações |
| `cleanup.sh` | Remove logs/backups antigos e recursos Docker ociosos |
| `health-monitor.sh` | Verificação manual e relatórios de saúde |

## Fluxo de deploy

```
build.sh → backup.sh → health check pré-deploy → docker-compose up -d api
         → health check pós-deploy → (OK) deploy dashboard
                                   → (FAIL) rollback.sh
```

## Zero Downtime

O `deploy.sh` sobe o novo container da API antes de remover o antigo.
O load balancer (nginx) continua servindo o container antigo durante a transição.

## Rollback

O rollback é acionado automaticamente pelo `deploy.sh` em caso de falha.
Pode ser executado manualmente:

```bash
# Rollback para o backup mais recente
./scripts/rollback.sh

# Rollback para backup específico
./scripts/rollback.sh backups/20260101_120000
```

## Logs

Todos os scripts gravam logs em `logs/` com timestamp no nome do arquivo.
Logs com mais de 30 dias são removidos automaticamente pelo `cleanup.sh`.
