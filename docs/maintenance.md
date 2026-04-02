# Scripts de Manutenção

## cleanup.sh

Remove automaticamente:
- Logs com mais de 30 dias (`logs/`)
- Backups com mais de 7 dias (`backups/`)
- Imagens Docker não utilizadas (`docker image prune`)
- Volumes Docker órfãos (`docker volume prune`)
- Registros de `health_checks` com mais de 30 dias no banco

Recomendado agendar via cron:
```cron
0 3 * * * /caminho/TF05/scripts/cleanup.sh
```

## backup.sh

Gera:
- `backups/<timestamp>/db.sql.gz` — dump comprimido do PostgreSQL
- `backups/<timestamp>/config/` — cópia dos arquivos YAML de configuração
- `backups/<timestamp>/metadata.json` — timestamp e diretório do backup

Retenção automática: backups com mais de 7 dias são removidos.

## health-monitor.sh

```bash
# Verificação rápida de todos os serviços
./scripts/health-monitor.sh --check-all

# Relatório completo com uptime e alertas
./scripts/health-monitor.sh --report

# Monitoramento contínuo (atualiza a cada 15s)
./scripts/health-monitor.sh --watch
```

## Otimização do banco

Para otimizar manualmente:
```bash
docker-compose exec db psql -U monitor -d monitoring -c "VACUUM ANALYZE;"
```

Os índices criados em `init.sql` garantem performance nas consultas mais frequentes:
- `health_checks(service_id, checked_at DESC)`
- `alerts(service_id, resolved)`
- `metrics(service_id, recorded_at DESC)`
