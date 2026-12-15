# Parte D — Resultados (execução de 14/12/2026)

Ambiente: notebook i5-1155G7 (4 núcleos/8 threads), 15,8 GB RAM, Windows 11, Docker Desktop (VM WSL2 com 8 CPUs / 7,65 GiB).
JMeter 5.6.3 rodando na mesma máquina que o sistema (concorre por CPU; ver ameaças à validade).

## Carga — 50 usuários, rampa 60 s, 5 min (14:28–14:33)
| Requisição | Amostras | Média (ms) | p95 (ms) | Máx (ms) | Erros |
|---|---|---|---|---|---|
| 01 Login | 50 | 78 | 111 | 157 | 0% |
| 02 Painel inicial | 1353 | 13 | 22 | 118 | 0% |
| 03 Notificações não lidas | 1338 | 6 | 9 | 73 | 0% |
| 04 Médicos ativos | 1328 | 7 | 10 | 73 | 0% |
| **05 Horários livres (RNF03)** | 1317 | 8 | **12** | 119 | **0%** |
| **06 Agenda do dia (RNF03)** | 1314 | 8 | **13** | 53 | **0%** |
| Total | 6700 | 9 | 17 | 157 | 0% (22,4 req/s) |

**RNF03 atendido** (p95 < 800 ms e erros < 1%).

## Stress — degraus de 2 min (14:35–14:50); janelas sem os 20 s de rampa
| Degrau | Usuários | req/s | Média (ms) | p95 total | p95 05 | p95 06 | p99 | Máx | Erros | CPU api méd/máx | CPU mongo méd/máx |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 50 | 24,7 | 8 | 16 | 12 | 14 | 25 | 76 | 0% | 14% / 25% | 16% / 63% |
| 2 | 100 | 49,8 | 8 | 17 | 13 | 13 | 28 | 115 | 0% | 23% / 34% | 13% / 51% |
| 3 | 150 | 74,8 | 8 | 21 | 17 | 17 | 40 | 113 | 0% | 35% / 62% | 19% / 73% |
| 4 | 200 | 99,0 | 11 | 31 | 29 | 27 | 70 | 274 | 0% | 46% / 87% | 26% / 88% |
| 5 | 300 | 147,4 | 37 | 169 | 155 | 152 | 386 | 1053 | 0% | 68% / 103% | 33% / 100% |
| 6 | 400 | 159,5 | 419 | **1638** | **1626** | **1561** | 5990 | 8575 | 0% | **96% / 126%** | 46% / 117% |
| Recuperação | 50 | 24,5 | 8 | 18 | 13 | 14 | 27 | 122 | 0% | 14% / 25% | 14% / 60% |

CPU em % de 1 núcleo, como no `docker stats` (fonte: resultados/docker-stats-stress.csv, coleta a cada ~2 s).

## Análise
- **Capacidade (dentro do RNF03):** 300 usuários simultâneos (~147 req/s, p95 ≈ 155 ms). Em 400 usuários o p95 das requisições 05/06 sobe para ~1,6 s e o RNF03 deixa de ser atendido.
- **Saturação:** de 300 para 400 usuários a vazão cresce só 8% (147 → 160 req/s) enquanto o p95 cresce ~10×: o sistema chegou ao teto de processamento (~160 req/s) e o excedente vira fila.
- **Ruptura (erros > 5% ou p95 > 5 s):** não atingida no degrau como um todo (0 erros; p95 do degrau 1,6 s). Na entrada do degrau de 400, houve janelas de 10 s com p95 de 5,6 s e 7,2 s (aos 610 s e 640 s), sem erros — sinal de que a ruptura está próxima, acima de 400 usuários.
- **Recuperação:** completa. Ao voltar para 50 usuários, p95 = 18 ms e CPU da API ≈ 14%, iguais ao degrau 1.
- **Gargalo:** a API Node.js. Com 400 usuários ela fica em ~96% de CPU em média (picos de 126%), ou seja, um núcleo inteiro — o Node executa o código da aplicação numa única thread (event loop). O MongoDB fica em ~46% em média. Contribuem: log `morgan("dev")` de cada requisição e consultas sem índice em Consulta.
- **Memória:** estável (API ≤ 202 MiB, Mongo ≤ 416 MiB); sem indício de vazamento.

## Ameaças à validade
- Gerador de carga (JMeter) e sistema na mesma máquina: parte da CPU foi usada pelo próprio JMeter e pela stack de monitoramento; os números reais em servidor dedicado tendem a ser melhores.
- Faixa de stress reduzida preventivamente (até 400 usuários) por limite de hardware do notebook.
- Outros contêineres de projeto pessoal (luft-*) permaneceram ligados, ociosos.
- Janela do `docker stats` não foi capturada no pico (tela bloqueada); a evidência equivalente é o CSV coletado do mesmo comando e os gráficos gerados dele.

Gráficos: `carga-linha-do-tempo.png`, `stress-linha-do-tempo.png`, `stress-por-degrau.png`. Relatórios HTML do JMeter: `relatorios/carga` e `relatorios/stress`.
