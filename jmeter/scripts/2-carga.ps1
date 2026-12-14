. "$PSScriptRoot\comum.ps1"
Log "=== 2 CARGA (50 usuarios, 5 min) ==="
Invoke-Seed
Start-Sleep 10
Push-Location $J
$job = Start-StatsLogger (Join-Path $J 'resultados\docker-stats-carga.csv')
Log "Inicio do teste de carga"
& $JMETER -n -t carga.jmx -l resultados\carga.jtl -f -e -o relatorios\carga "-Jjmeter.reportgenerator.overall_granularity=5000" -j logs\carga-jmeter.log 2>&1 | Tee-Object -FilePath logs\carga-console.txt
Log "Fim do teste de carga"
Stop-Job $job; Remove-Job $job
Pop-Location
Done '2-carga'
