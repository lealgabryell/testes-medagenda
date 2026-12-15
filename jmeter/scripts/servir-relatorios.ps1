# Serve os relatorios HTML do JMeter em http://localhost:8099/ (somente leitura, somente esta maquina). Feche a janela para parar.
$raiz = (Resolve-Path (Join-Path $PSScriptRoot '..\relatorios')).Path
$l = New-Object System.Net.HttpListener
$l.Prefixes.Add('http://localhost:8099/')
$l.Start()
Write-Host "Servindo $raiz em http://localhost:8099/carga/index.html e /stress/index.html  (feche esta janela para parar)"
$tipos = @{'.html'='text/html; charset=utf-8';'.js'='application/javascript';'.css'='text/css';'.json'='application/json';'.png'='image/png';'.gif'='image/gif';'.svg'='image/svg+xml';'.woff'='font/woff';'.woff2'='font/woff2';'.ttf'='font/ttf';'.eot'='application/vnd.ms-fontobject';'.map'='application/json'}
while ($l.IsListening) {
  $c = $l.GetContext()
  try {
    $rel = [Uri]::UnescapeDataString($c.Request.Url.AbsolutePath.TrimStart('/')) -replace '/','\'
    if ($rel -eq '') { $rel = 'stress\index.html' }
    $f = [IO.Path]::GetFullPath((Join-Path $raiz $rel))
    if ($f.StartsWith($raiz) -and (Test-Path $f -PathType Leaf)) {
      $b = [IO.File]::ReadAllBytes($f); $e = [IO.Path]::GetExtension($f).ToLower()
      $c.Response.ContentType = $(if ($tipos[$e]) { $tipos[$e] } else { 'application/octet-stream' })
      $c.Response.OutputStream.Write($b, 0, $b.Length)
    } else { $c.Response.StatusCode = 404 }
  } catch { $c.Response.StatusCode = 500 }
  $c.Response.Close()
}
