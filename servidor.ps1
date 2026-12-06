# Servidor local para el Reproductor con acordes.
# YouTube solo reproduce videos incrustados si la pagina se abre desde http://localhost, no desde un archivo.
$port = 8765
$root = [IO.Path]::GetFullPath((Split-Path -Parent $MyInvocation.MyCommand.Path))
$url = "http://localhost:$port/"
$l = New-Object System.Net.HttpListener
$l.Prefixes.Add($url)
try { $l.Start() } catch { Start-Process $url; exit }   # ya estaba abierto: solo abre el navegador
Start-Process $url
Write-Host ""
Write-Host "  Reproductor con acordes abierto en $url"
Write-Host "  Deja esta ventana abierta mientras lo usas. Cierrala para apagarlo."
Write-Host ""
$types = @{ '.html'='text/html; charset=utf-8'; '.js'='text/javascript; charset=utf-8'; '.css'='text/css; charset=utf-8'; '.json'='application/json; charset=utf-8'; '.png'='image/png'; '.ico'='image/x-icon' }
while ($l.IsListening) {
  $ctx = $l.GetContext()
  try {
    $p = [Uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath.TrimStart('/'))
    if ($p -eq '') { $p = 'index.html' }
    $full = [IO.Path]::GetFullPath((Join-Path $root $p))
    if ($full.StartsWith($root) -and (Test-Path -LiteralPath $full -PathType Leaf)) {
      $b = [IO.File]::ReadAllBytes($full)
      $ext = [IO.Path]::GetExtension($full).ToLower()
      $ctx.Response.ContentType = $(if ($types[$ext]) { $types[$ext] } else { 'application/octet-stream' })
      $ctx.Response.Headers.Add('Cache-Control', 'no-cache')
      $ctx.Response.OutputStream.Write($b, 0, $b.Length)
    } else { $ctx.Response.StatusCode = 404 }
  } catch {} finally { $ctx.Response.Close() }
}
