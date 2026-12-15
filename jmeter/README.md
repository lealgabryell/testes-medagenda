# Parte D · Testes de carga e de stress com o JMeter

Testes de desempenho do backend do MedAgenda (API REST), conforme o capítulo 3 do enunciado da Entrega 2.
Executados com o Apache JMeter 5.6.3 em modo não gráfico, contra o MedAgenda local (Docker Compose).

## Estrutura

```
jmeter/
├── usuarios.csv            contas usadas pelos usuários virtuais (Passo 4)
├── carga.jmx               plano do teste de carga: 50 usuários, ramp-up 60 s, 5 min (Passo 5)
├── stress.jmx              plano do teste de stress: degraus de 50 a 400 usuários + 3 min de recuperação (Passo 9)
├── resultados/             arquivos .jtl (uma linha por requisição) e CSV do docker stats
├── relatorios/carga/       relatório HTML do teste de carga (index.html)
├── relatorios/stress/      relatório HTML do teste de stress (index.html)
├── evidencias/             prints usados no documento
├── logs/                   logs de execução e do ambiente
├── monitoramento/          Prometheus + Grafana + InfluxDB + exporters (docker compose separado)
├── scripts/                scripts PowerShell de execução
└── 0-PREPARAR.cmd · 1-SMOKE.cmd · 2-CARGA.cmd · 3-STRESS.cmd
```

## Pré-requisitos

- Java 17 ou 21 e Apache JMeter 5.6.3 (`JMETER_BIN` aponta para o `jmeter.bat`; padrão: `%USERPROFILE%\Downloads\apache-jmeter-5.6.3\bin\jmeter.bat`).
- Docker Desktop com o MedAgenda em `..\..\medagenda` (ou defina `MEDAGENDA_DIR`).

## Como executar (Windows)

Dê duplo clique, na ordem:

| Arquivo | O que faz | Duração |
|---|---|---|
| `0-PREPARAR.cmd` | registra o ambiente, sobe o MedAgenda e a stack de monitoramento | ~3 min |
| `1-SMOKE.cmd` | seed + teste com 1 usuário por 20 s (Passo 6) | ~1 min |
| `2-CARGA.cmd` | seed + teste de carga + relatório HTML (Passo 7) | ~6 min |
| `3-STRESS.cmd` | seed + teste de stress + relatório HTML; abre o `docker stats` ao vivo (Passo 10) | ~16 min |

Comandos equivalentes, na pasta `jmeter`:

```
jmeter.bat -n -t carga.jmx  -l resultados\carga.jtl  -f -e -o relatorios\carga  -Jjmeter.reportgenerator.overall_granularity=5000
jmeter.bat -n -t stress.jmx -l resultados\stress.jtl -f -e -o relatorios\stress -Jjmeter.reportgenerator.overall_granularity=10000
```

Antes de cada execução: `docker compose exec api npm run seed` na pasta do MedAgenda.

O `carga.jmx` aceita `-Jusuarios=`, `-Jrampup=` e `-Jduracao=` (padrão 50, 60 e 300), usados no smoke test com 1 usuário.

## Monitoramento (Grafana)

`monitoramento/docker-compose.yml` sobe, sem alterar o MedAgenda:

| Serviço | Porta | Papel |
|---|---|---|
| Grafana | http://localhost:3001 | dashboard "MedAgenda · Parte D" (JMeter + contêineres + MongoDB) |
| Prometheus | 9090 | coleta a cada 5 s |
| docker_exporter | 9417 | CPU e memória por contêiner (mesma API do `docker stats`) |
| mongodb_exporter | 9216 | operações e conexões do MongoDB |
| InfluxDB 1.8 | 8086 | recebe as métricas do JMeter pelo Backend Listener nativo |

O Backend Listener do InfluxDB só alimenta o Grafana. Sem o InfluxDB no ar, ele apenas registra avisos no log e não interfere nos resultados.
