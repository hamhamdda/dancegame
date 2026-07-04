# run_server.ps1 - Pink Beat Dance local server
# Usage: powershell -ExecutionPolicy Bypass -File .\run_server.ps1

$Port = 8080
$Root = $PSScriptRoot

$Listener = [System.Net.HttpListener]::new()
$Listener.Prefixes.Add("http://localhost:${Port}/")

try {
    $Listener.Start()
} catch {
    Write-Host "ERROR: Cannot start server on port $Port" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Read-Host "Press Enter to exit"
    exit 1
}

Write-Host ""
Write-Host "Pink Beat Dance - Server Running" -ForegroundColor Magenta
Write-Host "Local:  http://localhost:${Port}/" -ForegroundColor Yellow

$IP = (Get-NetIPAddress -AddressFamily IPv4 |
       Where-Object { $_.IPAddress -notmatch '^(127\.|169\.254\.)' } |
       Sort-Object PrefixLength |
       Select-Object -First 1).IPAddress

if ($IP) {
    Write-Host "WiFi:   http://${IP}:${Port}/" -ForegroundColor Cyan
    Write-Host "Share the WiFi link with friends on the same network!" -ForegroundColor Green
}

Write-Host "Press Ctrl+C to stop." -ForegroundColor DarkGray
Write-Host ""

$MimeTypes = @{
    '.html' = 'text/html; charset=utf-8'
    '.css'  = 'text/css'
    '.js'   = 'application/javascript'
    '.json' = 'application/json'
    '.png'  = 'image/png'
    '.jpg'  = 'image/jpeg'
    '.jpeg' = 'image/jpeg'
    '.gif'  = 'image/gif'
    '.svg'  = 'image/svg+xml'
    '.wav'  = 'audio/wav'
    '.mp3'  = 'audio/mpeg'
    '.ogg'  = 'audio/ogg'
    '.ico'  = 'image/x-icon'
}

while ($Listener.IsListening) {
    try {
        $Context  = $Listener.GetContext()
        $Request  = $Context.Request
        $Response = $Context.Response

        $UrlPath = $Request.Url.AbsolutePath
        if ($UrlPath -eq '/' -or $UrlPath -eq '') { $UrlPath = '/index.html' }

        $Clean    = $UrlPath.TrimStart('/').Replace('/', [System.IO.Path]::DirectorySeparatorChar)
        $FilePath = Join-Path $Root $Clean

        $Response.Headers.Add('Access-Control-Allow-Origin', '*')
        $Response.Headers.Add('Cache-Control', 'no-cache')

        if (Test-Path $FilePath -PathType Leaf) {
            $Ext  = [System.IO.Path]::GetExtension($FilePath).ToLower()
            $Mime = if ($MimeTypes.ContainsKey($Ext)) { $MimeTypes[$Ext] } else { 'application/octet-stream' }
            $Bytes = [System.IO.File]::ReadAllBytes($FilePath)

            $Response.StatusCode      = 200
            $Response.ContentType     = $Mime
            $Response.ContentLength64 = $Bytes.Length
            $Response.OutputStream.Write($Bytes, 0, $Bytes.Length)
        } else {
            $ErrMsg = '404 Not Found'
            $Msg    = [System.Text.Encoding]::UTF8.GetBytes($ErrMsg)
            $Response.StatusCode      = 404
            $Response.ContentType     = 'text/plain; charset=utf-8'
            $Response.ContentLength64 = $Msg.Length
            $Response.OutputStream.Write($Msg, 0, $Msg.Length)
        }

        $Response.Close()
    } catch { }
}

$Listener.Close()
