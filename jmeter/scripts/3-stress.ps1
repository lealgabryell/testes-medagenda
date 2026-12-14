. "$PSScriptRoot\comum.ps1"
Log "=== 3 STRESS (degraus 50-100-150-200-300-400 + recuperacao, 15 min) ==="
Invoke-Seed
Start-Sleep 10
Push-Location $MED; $ids = (docker compose ps -q) -join ' '; Pop-Location
Start-Process cmd -ArgumentList "/k title docker stats - MedAgenda && docker stats $ids"
Push-Location $J
$job = Start-StatsLogger (Join-Path $J 'resultados\docker-stats-stress.csv')
Log "Inicio do teste de stress"
& $JMETER -n -t stress.jmx -l resultados\stress.jtl -f -e -o relatorios\stress "-Jjmeter.reportgenerator.overall_granularity=10000" -j logs\stress-jmeter.log 2>&1 | Tee-Object -FilePath logs\stress-console.txt
Log "Fim do teste de stress"
Stop-Job $job; Remove-Job $job
Push-Location $MED; docker compose ps 2>&1 | Out-File (Join-Path $LOGS 'medagenda-ps-pos-stress.txt') -Encoding utf8; Pop-Location
Pop-Location
Done '3-stress'
