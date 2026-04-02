# Healthchecks

## Tipos implementados

### HTTP (`http_check.py`)
Faz uma requisição GET ao endpoint configurado e valida o status code.
Suporta headers customizados (ex: Authorization).

### Database (`db_check.py`)
Conecta ao PostgreSQL e executa uma query de validação (`SELECT 1`).
Mede o tempo de resposta da conexão + execução.

### TCP (`custom_check.py` → `check_tcp`)
Abre uma conexão TCP na porta configurada (ex: Redis :6379).
Útil para serviços sem endpoint HTTP.

### System Resources (`custom_check.py` → `check_system_resources`)
Verifica CPU, memória e disco do host via `psutil`.
Retorna `degraded` ou `unhealthy` conforme os thresholds de `thresholds.yml`.

## Configuração (`config/healthchecks.yml`)

```yaml
healthchecks:
  meu-servico:
    type: http          # http | database | tcp
    url: http://host/health
    interval: 30s
    timeout: 10s
    retries: 3
    expected_status: 200
```

## Ciclo de verificação

O `monitor_loop` em `app.py` executa todos os checks a cada 15 segundos,
persiste os resultados no banco e dispara alertas quando os thresholds são violados.

## Histórico

Todos os resultados são armazenados na tabela `health_checks`.
A API expõe `/metrics?hours=N` para consulta histórica.
