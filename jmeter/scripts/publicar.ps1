# Publica a pasta jmeter/ no GitHub com a SUA conta (git do Windows). Sem coautoria.
$ErrorActionPreference = 'Continue'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$log = Join-Path $PSScriptRoot '..\logs\publicar-git.log'
function G {
  $saida = & cmd /c "git -c safe.directory=* -C `"$repo`" $args 2>&1"
  $saida | ForEach-Object { Write-Host "$_"; Add-Content -Path $log -Value "$_" }
  return $LASTEXITCODE
}
Add-Content -Path $log -Value "=== $(Get-Date -Format o)"
$b = 'parte-d-jmeter'
$atual = (& cmd /c "git -c safe.directory=* -C `"$repo`" rev-parse --abbrev-ref HEAD").Trim()
if ($atual -ne $b) {
  $existe = & cmd /c "git -c safe.directory=* -C `"$repo`" branch --list $b"
  if ($existe) { $null = G "checkout $b" } else { $null = G "checkout -b $b" }
}
$null = G "add jmeter"
$null = G "status --short"
$c = G "commit -m `"Parte D: testes de carga e stress com JMeter`" -m `"Planos carga.jmx e stress.jmx, contas de teste, resultados (.jtl), relatorios HTML, evidencias e monitoramento (Grafana, Prometheus, InfluxDB).`""
$p = G "push -u origin $b"
Write-Host ""
if ($p -eq 0) { Write-Host "Pronto: branch $b publicada. Abra o GitHub para criar o Pull Request." } else { Write-Host "O push falhou (codigo $p). Veja as mensagens acima ou o arquivo logs\publicar-git.log." }
