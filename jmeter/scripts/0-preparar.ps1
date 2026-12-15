. "$PSScriptRoot\comum.ps1"
Log "=== 0 PREPARAR ==="
$amb = Join-Path $LOGS 'ambiente.txt'
& {
  "Data: " + (Get-Date -Format o)
  Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors | Format-List | Out-String
  "RAM_GB=" + [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)
  (Get-CimInstance Win32_OperatingSystem | ForEach-Object { $_.Caption + ' ' + $_.Version })
  "--- Java"; cmd /c "java -version 2>&1"
  "--- JMeter"; cmd /c """$JMETER"" --version 2>&1" | Select-Object -Last 12
  "--- Docker"; docker version --format 'Client {{.Client.Version}} / Server {{.Server.Version}}'; docker compose version
  docker info --format 'Docker VM: CPUs={{.NCPU}} Mem={{.MemTotal}} OS={{.OperatingSystem}} Kernel={{.KernelVersion}}'
} *>&1 | Out-File $amb -Encoding utf8

if (-not (Test-Path (Join-Path $MED 'docker-compose.yml'))) { Log "ERRO: MedAgenda nao encontrado em $MED"; Done '0-preparar'; exit 1 }
Log "Subindo o MedAgenda em $MED"
Push-Location $MED; docker compose up -d --build 2>&1 | Out-File (Join-Path $LOGS 'medagenda-up.log') -Encoding utf8; docker compose ps 2>&1 | Out-File (Join-Path $LOGS 'medagenda-ps.txt') -Encoding utf8; Pop-Location
Wait-Api | Out-Null

Log "Subindo a stack de monitoramento"
docker compose -f (Join-Path $J 'monitoramento\docker-compose.yml') up -d 2>&1 | Out-File (Join-Path $LOGS 'monitoramento-up.log') -Encoding utf8
Start-Sleep 25
foreach ($u in @('http://localhost:9417/metrics', 'http://localhost:9216/metrics')) {
  try { (Invoke-WebRequest -UseBasicParsing $u -TimeoutSec 20).Content -split "`n" | Where-Object { $_ -notmatch '^#' } | Select-Object -First 80 | Out-File (Join-Path $LOGS ("metricas-" + ([uri]$u).Port + ".txt")) -Encoding utf8 } catch { Log "Falha lendo $u : $_" }
}
try { (Invoke-WebRequest -UseBasicParsing 'http://localhost:3001/api/health' -TimeoutSec 20).Content | Out-File (Join-Path $LOGS 'grafana-health.txt') -Encoding utf8 } catch { Log "Grafana ainda nao respondeu" }
try { $null = Invoke-WebRequest -UseBasicParsing 'http://localhost:8086/ping' -TimeoutSec 10; Log "InfluxDB ok" } catch { Log "InfluxDB nao respondeu" }
docker ps --format '{{.Names}} | {{.Image}} | {{.Status}}' | Out-File (Join-Path $LOGS 'docker-ps.txt') -Encoding utf8
Done '0-preparar'
