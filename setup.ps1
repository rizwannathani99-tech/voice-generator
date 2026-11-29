# Voice Studio - one-click setup + launcher (Windows).
# Finds or downloads Node.js and ffmpeg (portable, kept in .\.runtime, no admin rights needed),
# installs dependencies, starts the studio and opens the browser.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
$root = $PSScriptRoot
Set-Location $root
$rt = Join-Path $root '.runtime'
New-Item -ItemType Directory -Force $rt | Out-Null
$port = if ($env:PORT) { $env:PORT } else { '3000' }
$url = "http://localhost:$port"

function Say($m) { Write-Host "  $m" }
function Step($m) { Write-Host ""; Write-Host "== $m" -ForegroundColor Magenta }

Write-Host ""
Write-Host "  VOICE STUDIO" -ForegroundColor Magenta
Write-Host "  ------------"

# tar.exe (built into Windows 10 1803+) unzips far faster than Expand-Archive and handles long paths.
function Expand-Zip($zip, $dest) {
    New-Item -ItemType Directory -Force $dest | Out-Null
    $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
    if (Test-Path $tar) {
        & $tar -xf $zip -C $dest
        if ($LASTEXITCODE -ne 0) { throw "Could not unpack $zip" }
    } else { Expand-Archive $zip -DestinationPath $dest -Force }
}

function Open-Studio {
    if ($env:VOICE_STUDIO_NO_BROWSER -ne '1') { Start-Process $url }
}

# Already running? just open it.
try {
    $r = Invoke-WebRequest "$url/api/health" -UseBasicParsing -TimeoutSec 2
    if ($r.StatusCode -eq 200) { Say "Voice Studio is already running - opening it."; Open-Studio; exit 0 }
} catch { }

# ---------- Node.js (needs 22.5+) ----------
function Test-Node($exe) {
    try {
        $v = & $exe -v 2>$null
        if ($v -match '^v(\d+)\.(\d+)') { $maj = [int]$matches[1]; $min = [int]$matches[2]; return ($maj -gt 22 -or ($maj -eq 22 -and $min -ge 5)) }
    } catch { }
    return $false
}
Step "Checking Node.js"
$nodeExe = $null
$cmd = Get-Command node -ErrorAction SilentlyContinue
if ($cmd -and (Test-Node $cmd.Source)) { $nodeExe = $cmd.Source; Say "Using installed Node.js: $(& $nodeExe -v)" }
$local = Join-Path $rt 'node\node.exe'
if (-not $nodeExe -and (Test-Path $local) -and (Test-Node $local)) { $nodeExe = $local; Say "Using bundled Node.js: $(& $nodeExe -v)" }
if (-not $nodeExe) {
    Say "Node.js 22.5+ not found - downloading a portable copy (one time, about 30 MB)..."
    $idx = Invoke-RestMethod 'https://nodejs.org/dist/index.json'
    $rel = $idx | Where-Object { $_.lts -and ($_.files -contains 'win-x64-zip') } | Select-Object -First 1
    if (-not $rel) { throw "Could not find a Node.js release to download. Install Node.js 22.5+ from https://nodejs.org and run this again." }
    $name = "node-$($rel.version)-win-x64"
    $zip = Join-Path $rt 'node.zip'
    Invoke-WebRequest "https://nodejs.org/dist/$($rel.version)/$name.zip" -OutFile $zip
    Say "Unpacking..."
    if (Test-Path (Join-Path $rt $name)) { Remove-Item (Join-Path $rt $name) -Recurse -Force }
    Expand-Zip $zip $rt
    if (Test-Path (Join-Path $rt 'node')) { Remove-Item (Join-Path $rt 'node') -Recurse -Force }
    Rename-Item (Join-Path $rt $name) 'node'
    Remove-Item $zip -Force
    $nodeExe = $local
    Say "Node.js ready: $(& $nodeExe -v)"
}
$nodeDir = Split-Path $nodeExe
$env:Path = "$nodeDir;$env:Path"

# ---------- ffmpeg ----------
Step "Checking ffmpeg"
$ffDir = $null
$f1 = Get-Command ffmpeg -ErrorAction SilentlyContinue
$f2 = Get-Command ffprobe -ErrorAction SilentlyContinue
if ($f1 -and $f2) { Say "Using installed ffmpeg." }
else {
    $ffBin = Join-Path $rt 'ffmpeg\bin'
    if (-not ((Test-Path (Join-Path $ffBin 'ffmpeg.exe')) -and (Test-Path (Join-Path $ffBin 'ffprobe.exe')))) {
        Say "ffmpeg not found - downloading a portable copy (one time, about 90 MB)..."
        $zip = Join-Path $rt 'ffmpeg.zip'
        $tmp = Join-Path $rt 'ffmpeg-tmp'
        if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
        Invoke-WebRequest 'https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip' -OutFile $zip
        Say "Unpacking..."
        Expand-Zip $zip $tmp
        $inner = Get-ChildItem $tmp -Directory | Select-Object -First 1
        if (-not $inner -or -not (Test-Path (Join-Path $inner.FullName 'bin\ffmpeg.exe'))) { throw "The ffmpeg download had an unexpected layout. Install ffmpeg manually and run this again." }
        if (Test-Path (Join-Path $rt 'ffmpeg')) { Remove-Item (Join-Path $rt 'ffmpeg') -Recurse -Force }
        Move-Item $inner.FullName (Join-Path $rt 'ffmpeg')
        Remove-Item $tmp -Recurse -Force
        Remove-Item $zip -Force
    }
    $ffDir = $ffBin
    $env:Path = "$ffDir;$env:Path"
    Say "ffmpeg ready."
}

# ---------- dependencies ----------
Step "Checking dependencies"
if (-not (Test-Path (Join-Path $root 'node_modules\express'))) {
    Say "Installing dependencies (one time)..."
    $npm = Join-Path $nodeDir 'npm.cmd'
    if (-not (Test-Path $npm)) { $npm = 'npm' }
    & $npm install --no-fund --no-audit --omit=dev
    if ($LASTEXITCODE -ne 0) { throw "npm install failed - check your internet connection and run this again." }
} else { Say "Dependencies already installed." }

# ---------- key hint ----------
$hasKeyFile = (Test-Path (Join-Path $root 'key.env.txt')) -or (Test-Path (Join-Path $root 'key.env')) -or (Test-Path (Join-Path $root '.env'))
$hasDb = Test-Path (Join-Path $root 'data\studio.db')
if (-not $hasKeyFile -and -not $hasDb) {
    Write-Host ""
    Say "First run on this computer: open API Settings in the studio and paste your HeyGen API key."
    Say "(Or put the key in a file named key.env.txt next to this file and restart.)"
}

# ---------- start ----------
Step "Starting Voice Studio at $url"
Say "Keep this window open while you use the studio. Close it (or press Ctrl+C) to stop."
if ($env:VOICE_STUDIO_NO_BROWSER -ne '1') {
    Start-Job -ScriptBlock { param($u) Start-Sleep -Seconds 4; Start-Process $u } -ArgumentList $url | Out-Null
}
& $nodeExe --disable-warning=ExperimentalWarning (Join-Path $root 'server\server.js')
exit $LASTEXITCODE
