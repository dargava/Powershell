# Watch-SumatraPDFPosition.ps1
# Monitors SumatraPDF every 2000ms and moves it back if it has been repositioned.
# Waits for SumatraPDF to start if it is not running yet.
# Usage: .\Watch-SumatraPDFPosition.ps1 -Screen 2 [-X 100 -Y 100] [-Width 1280 -Height 800] [-Verbose]
#        .\Watch-SumatraPDFPosition.ps1 -X 100 -Y 100 [-Width 1280 -Height 800] [-Verbose]

param (
    [int]$Screen = 0,
    [int]$X = 0,
    [int]$Y = 0,
    [int]$Width = 0,
    [int]$Height = 0,
    [int]$Interval = 2000,
    [switch]$Verbose
)

$scriptPath = Join-Path $PSScriptRoot "Move-SumatraPDFWindow.ps1"
if (-not (Test-Path $scriptPath)) { Write-Host "Move-SumatraPDFWindow.ps1 not found next to this script." -ForegroundColor Red; exit }

# Build argument string to pass to powershell subprocess
$argString = "-NonInteractive -NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`" -X $X -Y $Y"
if ($Screen -gt 0) { $argString += " -Screen $Screen" }
if ($Width  -gt 0) { $argString += " -Width $Width"   }
if ($Height -gt 0) { $argString += " -Height $Height" }
if ($Verbose)      { $argString += " -Verbose"         }

if ($Verbose) { Write-Host "Watching every ${Interval}ms. Press Ctrl+C to stop." -ForegroundColor Cyan }

while ($true) {
    $proc = Get-Process -Name "SumatraPDF" -ErrorAction SilentlyContinue
    if ($proc) {
        Start-Process powershell -ArgumentList $argString -Wait -WindowStyle Hidden
    } else {
        if ($Verbose) { Write-Host "SumatraPDF is not running, waiting..." -ForegroundColor Yellow }
    }
    Start-Sleep -Milliseconds $Interval
}
