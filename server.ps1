# Small local web server for the Starship page (http://127.0.0.1:8765).
# Runs only on this computer. Close the window to stop it.
param([string]$Root = $PSScriptRoot, [int]$Port = 8765)

$Root = (Resolve-Path $Root).Path
$url = "http://127.0.0.1:$Port/index.html"
$chrome = "C:\Program Files\Google\Chrome\Application\chrome.exe"

function Open-Page {
  if (Test-Path $chrome) { Start-Process $chrome -ArgumentList $url } else { Start-Process $url }
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
try { $listener.Start() } catch {
  # Server already running (e.g. second double-click): just open the page.
  Open-Page; exit
}

Write-Host "Server bezi na $url"
Write-Host "Nezatvaraj toto okno, kym pozeras stranku. Zatvorenim okna server vypnes."
Open-Page

$types = @{ '.html'='text/html; charset=utf-8'; '.jpg'='image/jpeg'; '.jpeg'='image/jpeg'; '.png'='image/png'; '.svg'='image/svg+xml'; '.css'='text/css'; '.js'='text/javascript' }

while ($listener.IsListening) {
  $ctx = $listener.GetContext()
  $rel = [uri]::UnescapeDataString($ctx.Request.Url.AbsolutePath.TrimStart('/'))
  if (-not $rel) { $rel = 'index.html' }
  $file = [System.IO.Path]::GetFullPath((Join-Path $Root $rel))
  if ($file.StartsWith($Root) -and (Test-Path $file -PathType Leaf)) {
    $bytes = [System.IO.File]::ReadAllBytes($file)
    $type = $types[[System.IO.Path]::GetExtension($file).ToLower()]
    if ($type) { $ctx.Response.ContentType = $type }
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
  } else {
    $ctx.Response.StatusCode = 404
  }
  $ctx.Response.Close()
}
