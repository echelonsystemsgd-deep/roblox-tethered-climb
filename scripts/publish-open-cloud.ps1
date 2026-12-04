param(
    [ValidateSet("Saved", "Published")]
    [string]$VersionType = "Published"
)

$ErrorActionPreference = "Stop"

# 1. Load .env.local if present (never committed to Git)
$envFile = Join-Path $PSScriptRoot "..\.env.local"
if (Test-Path $envFile) {
    Get-Content $envFile | ForEach-Object {
        $line = $_.Trim()
        if ($line -and -not $line.StartsWith("#") -and $line.Contains("=")) {
            $parts = $line.Split("=", 2)
            $key = $parts[0].Trim()
            $val = $parts[1].Trim()
            if (-not [Environment]::GetEnvironmentVariable($key)) {
                [Environment]::SetEnvironmentVariable($key, $val, "Process")
            }
        }
    }
}

$apiKey = $env:ROBLOX_OPEN_CLOUD_API_KEY
$universeId = $env:ROBLOX_UNIVERSE_ID
$placeId = $env:ROBLOX_PLACE_ID

if (-not $apiKey -or -not $universeId -or -not $placeId) {
    Write-Error "Missing ROBLOX_OPEN_CLOUD_API_KEY, ROBLOX_UNIVERSE_ID, or ROBLOX_PLACE_ID. Copy .env.example to .env.local and fill in your credentials."
    exit 1
}

$rokitBin = Join-Path $env:USERPROFILE ".rokit\bin"
$stylua = Join-Path $rokitBin "stylua.exe"
$selene = Join-Path $rokitBin "selene.exe"
$rojo = Join-Path $rokitBin "rojo.exe"

Write-Host "[1/4] Checking Luau formatting (StyLua)..." -ForegroundColor Cyan
& $stylua --check src/
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[2/4] Running static analysis (Selene)..." -ForegroundColor Cyan
& $selene src/
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[3/4] Building verified place file (build/tethered.rbxl)..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path "build" | Out-Null
& $rojo build default.project.json -o build/tethered.rbxl
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[4/4] Publishing to Roblox Open Cloud (Universe $universeId / Place $placeId / $VersionType)..." -ForegroundColor Cyan
$uri = "https://apis.roblox.com/universes/v1/$universeId/places/$placeId/versions?versionType=$VersionType"
$bytes = [System.IO.File]::ReadAllBytes((Resolve-Path "build/tethered.rbxl"))

$headers = @{
    "x-api-key"    = $apiKey
    "Content-Type" = "application/octet-stream"
}

$response = Invoke-RestMethod -Uri $uri -Method Post -Headers $headers -Body $bytes
Write-Host "SUCCESS! Published TETHERED -> Version Number: $($response.versionNumber)" -ForegroundColor Green
