# Servidor local para el Reproductor con acordes.
# YouTube solo reproduce videos incrustados si la pagina se abre desde http://localhost, no desde un archivo.
# Tambien sirve los videos de la carpeta "Canciones" (con soporte para adelantar y retroceder).
$port = 8765
$root = [IO.Path]::GetFullPath((Split-Path -Parent $MyInvocation.MyCommand.Path))
$songsDir = Join-Path $root 'Canciones'
$url = "http://localhost:$port/"
$l = New-Object System.Net.HttpListener
$l.Prefixes.Add($url)
try { $l.Start() } catch { Start-Process $url; exit }   # ya estaba abierto: solo abre el navegador
if (-not (Test-Path -LiteralPath $songsDir)) { New-Item -ItemType Directory -Path $songsDir | Out-Null }
Start-Process $url
Write-Host ""
Write-Host "  Reproductor con acordes abierto en $url"
Write-Host "  Pon tus videos o audios en la carpeta: $songsDir"
Write-Host "  Deja esta ventana abierta mientras lo usas. Cierrala para apagarlo."
Write-Host ""
$types = @{
  '.html'='text/html; charset=utf-8'; '.js'='text/javascript; charset=utf-8'; '.css'='text/css; charset=utf-8'
  '.json'='application/json; charset=utf-8'; '.png'='image/png'; '.ico'='image/x-icon'
  '.mp4'='video/mp4'; '.m4v'='video/mp4'; '.webm'='video/webm'; '.mkv'='video/x-matroska'; '.mov'='video/quicktime'; '.ogv'='video/ogg'
  '.mp3'='audio/mpeg'; '.m4a'='audio/mp4'; '.aac'='audio/aac'; '.wav'='audio/wav'; '.ogg'='audio/ogg'; '.opus'='audio/ogg'; '.flac'='audio/flac'
}
$mediaExt = '^\.(mp4|m4v|webm|mkv|mov|ogv|mp3|m4a|aac|wav|ogg|opus|flac)$'
$chunk = [int64](4MB)

function Send-Text($res, $text, $type) {
  $b = [Text.Encoding]::UTF8.GetBytes($text)
  $res.ContentType = $type
  $res.ContentLength64 = $b.Length
  $res.OutputStream.Write($b, 0, $b.Length)
}

while ($l.IsListening) {
  $ctx = $l.GetContext()
  $req = $ctx.Request; $res = $ctx.Response
  $fs = $null
  try {
    $p = [Uri]::UnescapeDataString($req.Url.AbsolutePath.TrimStart('/'))
    if ($p -eq '') { $p = 'index.html' }

    if ($p -eq 'api/canciones') {
      $items = @()
      if (Test-Path -LiteralPath $songsDir) {
        $base = [IO.Path]::GetFullPath($songsDir).TrimEnd('\') + '\'
        $items = @(Get-ChildItem -LiteralPath $songsDir -Recurse -File |
          Where-Object { $_.Extension.ToLower() -match $mediaExt } |
          ForEach-Object { $_.FullName.Substring($base.Length).Replace('\', '/') })
      }
      $res.AddHeader('Cache-Control', 'no-store')
      Send-Text $res (ConvertTo-Json -InputObject @($items) -Compress) 'application/json; charset=utf-8'
      continue
    }

    $full = [IO.Path]::GetFullPath((Join-Path $root $p))
    if (-not ($full.StartsWith($root) -and (Test-Path -LiteralPath $full -PathType Leaf))) { $res.StatusCode = 404; continue }

    $ext = [IO.Path]::GetExtension($full).ToLower()
    $res.ContentType = $(if ($types[$ext]) { $types[$ext] } else { 'application/octet-stream' })
    $res.AddHeader('Accept-Ranges', 'bytes')
    if ($ext -eq '.html') { $res.AddHeader('Cache-Control', 'no-cache') }

    $fs = [IO.File]::Open($full, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
    $len = [int64]$fs.Length
    $start = [int64]0; $end = $len - 1
    $range = $req.Headers['Range']
    if ($range -and $range -match '^bytes=(\d*)-(\d*)') {
      if ($Matches[1] -ne '') {
        $start = [int64]$Matches[1]
        if ($Matches[2] -ne '') { $end = [int64]$Matches[2] } else { $end = [Math]::Min($len - 1, $start + $chunk - 1) }
      } elseif ($Matches[2] -ne '') {
        $start = [Math]::Max([int64]0, $len - [int64]$Matches[2])
      }
      if ($end -ge $len) { $end = $len - 1 }
      if ($start -ge $len -or $start -gt $end) {
        $res.StatusCode = 416; $res.AddHeader('Content-Range', "bytes */$len"); continue
      }
      $res.StatusCode = 206
      $res.AddHeader('Content-Range', "bytes $start-$end/$len")
    }
    $left = $end - $start + 1
    $res.ContentLength64 = $left
    [void]$fs.Seek($start, [IO.SeekOrigin]::Begin)
    $buf = New-Object byte[] 65536
    while ($left -gt 0) {
      $n = $fs.Read($buf, 0, [int][Math]::Min([int64]$buf.Length, $left))
      if ($n -le 0) { break }
      $res.OutputStream.Write($buf, 0, $n)
      $left -= $n
    }
  } catch {
  } finally {
    if ($fs) { $fs.Dispose() }
    try { $res.Close() } catch {}
  }
}
