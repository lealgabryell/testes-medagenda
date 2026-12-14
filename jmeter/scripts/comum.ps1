# Funcoes comuns da Parte D (JMeter). Caminhos podem ser trocados por variaveis de ambiente.
$ErrorActionPreference = 'Continue'
$J = Split-Path $PSScriptRoot -Parent            # pasta jmeter/
if ($env:MEDAGENDA_DIR) { $MED = $env:MEDAGENDA_DIR } else { $MED = Join-Path $J '..\..\medagenda' }
$LOGS = Join-Path $J 'logs'
New-Item -ItemType Directory -Force -Path $LOGS, (Join-Path $J 'resultados'), (Join-Path $J 'relatorios') | Out-Null

function Find-JMeter {
  $cache = Join-Path $LOGS 'jmeter-path.txt'
  if ($env:JMETER_BIN -and (Test-Path $env:JMETER_BIN)) { return $env:JMETER_BIN }
  if (Test-Path $cache) { $c = (Get-Content $cache -Raw).Trim(); if (Test-Path $c) { return $c } }
  $ferr = Join-Path $J '..\..\ferramentas'
  $candidatos = @("$env:USERPROFILE\Downloads\apache-jmeter-5.6.3\bin\jmeter.bat", "C:\ferramentas\apache-jmeter-5.6.3\bin\jmeter.bat", (Join-Path $ferr 'apache-jmeter-5.6.3\bin\jmeter.bat'))
  foreach ($c in $candidatos) { if (Test-Path $c) { Set-Content $cache $c; return $c } }
  foreach ($raiz in @("$env:USERPROFILE\Downloads", "$env:USERPROFILE\Desktop", "C:\ferramentas", "C:\tools", "$env:USERPROFILE\Documents\projetos\jmeter", "C:\Program Files")) {
    if (-not (Test-Path $raiz)) { continue }
    $f = Get-ChildItem $raiz -Recurse -Depth 4 -Filter jmeter.bat -ErrorAction SilentlyContinue | Where-Object { $_.DirectoryName -match 'bin$' } | Select-Object -First 1
    if ($f) { Set-Content $cache $f.FullName; return $f.FullName }
  }
  # Nao encontrado: baixa o JMeter 5.6.3 oficial da Apache
  New-Item -ItemType Directory -Force -Path $ferr | Out-Null
  $zip = Join-Path $ferr 'apache-jmeter-5.6.3.zip'
  Write-Host "Baixando o Apache JMeter 5.6.3..."
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $ProgressPreference = 'SilentlyContinue'
  Invoke-WebRequest -UseBasicParsing 'https://archive.apache.org/dist/jmeter/binaries/apache-jmeter-5.6.3.zip' -OutFile $zip
  Expand-Archive -Path $zip -DestinationPath $ferr -Force
  $b = Join-Path $ferr 'apache-jmeter-5.6.3\bin\jmeter.bat'
  Set-Content $cache $b; return $b
}
$JMETER = (Resolve-Path (Find-JMeter)).Path
$env:JMETER_HOME = Split-Path (Split-Path $JMETER)   # evita JMETER_HOME antigo/incorreto no ambiente

function Log($msg) { $l = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $msg; Write-Host $l; Add-Content -Path (Join-Path $LOGS 'execucao.log') -Value $l }

function Invoke-Seed {
  Log "Restaurando dados do MedAgenda (npm run seed)"
  Push-Location $MED; docker compose exec -T api npm run seed 2>&1 | Out-String | ForEach-Object { Add-Content (Join-Path $LOGS 'seed.log') $_ }; Pop-Location
}

function Wait-Api([int]$tentativas = 60) {
  for ($i = 1; $i -le $tentativas; $i++) {
    try { $r = Invoke-WebRequest -UseBasicParsing -Uri 'http://localhost:3000/api/medicos' -TimeoutSec 5 -ErrorAction Stop; Log "API respondeu $($r.StatusCode)"; return $true }
    catch { if ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -eq 401) { Log "API no ar (401 = pede login, como esperado)"; return $true } }
    Start-Sleep 5
  }
  Log "API NAO respondeu"; return $false
}

function Start-StatsLogger([string]$arquivo) {
  "timestamp;container;cpu;mem_uso;mem_pct;net_io;pids" | Set-Content $arquivo
  Start-Job -ArgumentList $arquivo -ScriptBlock {
    param($f)
    while ($true) {
      $ts = Get-Date -Format o
      docker stats --no-stream --format "{{.Name}};{{.CPUPerc}};{{.MemUsage}};{{.MemPerc}};{{.NetIO}};{{.PIDs}}" | ForEach-Object { "$ts;$_" } | Add-Content $f
      Start-Sleep 2
    }
  }
}

function Done([string]$nome) { Set-Content -Path (Join-Path $LOGS "$nome.done") -Value (Get-Date -Format o); Log "$nome concluido" }
