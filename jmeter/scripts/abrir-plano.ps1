. (Join-Path $PSScriptRoot "comum.ps1")
Log "Abrindo o JMeter (GUI) com carga.jmx"
Start-Process -FilePath $JMETER -ArgumentList @("-t", "`"$(Join-Path $J carga.jmx)`"") -WorkingDirectory (Split-Path $JMETER)
