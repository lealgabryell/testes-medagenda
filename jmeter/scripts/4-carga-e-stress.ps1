# Roda carga e stress em sequencia, sem intervencao. Espera o smoke atual terminar e so segue se ele passou.
. (Join-Path $PSScriptRoot 'comum.ps1')
Add-Type -Namespace W -Name P -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);'
[W.P]::SetThreadExecutionState([uint32]"0x80000001") | Out-Null   # impede suspensao enquanto este script roda
Log "=== 4 CARGA + STRESS automatico ==="
$jtl = Join-Path $J 'resultados\smoke.jtl'
# 1) espera o smoke (iniciado antes) terminar: ate 20 min
$limite = (Get-Date).AddMinutes(20)
while ((Get-Date) -lt $limite) {
  $rodando = Get-CimInstance Win32_Process -Filter "Name='java.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match 'ApacheJMeter' }
  if ((Test-Path $jtl) -and -not $rodando) { break }
  Start-Sleep 10
}
if (-not (Test-Path $jtl)) {
  Log "smoke.jtl nao existe; rodando o smoke agora"
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot '1-smoke.ps1')
}
# 2) valida o smoke: precisa ter as 6 requisicoes e nenhuma falha
$linhas = @(Import-Csv $jtl)
$falhas = @($linhas | Where-Object { $_.success -ne 'true' }).Count
$labels = @($linhas | Select-Object -ExpandProperty label -Unique).Count
Log "Smoke: $($linhas.Count) amostras, $labels requisicoes distintas, $falhas falhas"
if ($linhas.Count -eq 0 -or $falhas -gt 0 -or $labels -lt 6) {
  Log "ABORTADO: smoke nao passou; carga e stress nao foram executados"
  Done '4-carga-e-stress'; exit 1
}
# 3) carga (~6 min), pausa, stress (~16 min)
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot '2-carga.ps1')
Log "Pausa de 2 min entre carga e stress"
Start-Sleep 120
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot '3-stress.ps1')
[W.P]::SetThreadExecutionState([uint32]"0x80000000") | Out-Null
Done '4-carga-e-stress'
