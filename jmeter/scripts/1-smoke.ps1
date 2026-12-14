. "$PSScriptRoot\comum.ps1"
Log "=== 1 SMOKE (Passo 6: 1 usuario, 20 s) ==="
Log "JMeter: $JMETER"
docker compose -f (Join-Path $J 'monitoramento\docker-compose.yml') up -d 2>&1 | Out-File (Join-Path $LOGS 'monitoramento-up2.log') -Encoding utf8
docker compose -f (Join-Path $J 'monitoramento\docker-compose.yml') restart docker-exporter 2>&1 | Add-Content (Join-Path $LOGS 'monitoramento-up2.log')
& $JMETER --version 2>&1 | Out-File (Join-Path $LOGS 'jmeter-versao.txt') -Encoding utf8
Invoke-Seed
Start-Sleep 15
try { (Invoke-WebRequest -UseBasicParsing 'http://localhost:9417/metrics' -TimeoutSec 20).Content | Out-File (Join-Path $LOGS 'metricas-9417.txt') -Encoding utf8 } catch { Log "Falha lendo exporter: $_" }
Push-Location $J
& $JMETER -n -t carga.jmx -Jusuarios=1 -Jrampup=1 -Jduracao=20 -l resultados\smoke.jtl -f -j logs\smoke-jmeter.log 2>&1 | Out-File logs\smoke-console.txt -Encoding utf8
Import-Csv resultados\smoke.jtl | Group-Object label, responseCode, success | Select-Object Count, Name | Format-Table -AutoSize | Out-String | Out-File logs\smoke-resumo.txt -Encoding utf8
Import-Csv resultados\smoke.jtl | Where-Object { $_.success -ne 'true' } | Select-Object -First 15 label, responseCode, responseMessage, failureMessage, URL | Format-List | Out-String | Add-Content logs\smoke-resumo.txt
Pop-Location
Done '1-smoke'
