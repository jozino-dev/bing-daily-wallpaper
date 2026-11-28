# Bing Daily Wallpaper - Windows uninstaller
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File .\BingWallpaper-Uninstall-script.ps1
# Add -RemoveImages to delete downloaded images as well.

param([switch]$RemoveImages)

$ErrorActionPreference = "Stop"

$TaskName = "BingDailyWallpaper"
$Dest     = Join-Path $env:LOCALAPPDATA "BingWallpaper"

if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
    Write-Host "Scheduled task '$TaskName' removed"
}
else {
    Write-Host "Scheduled task '$TaskName' not found"
}

if (Test-Path $Dest) {
    # This script may run from $Dest itself: leave it so the folder can be removed
    Set-Location -Path $env:TEMP

    if ($RemoveImages) {
        Remove-Item -Path $Dest -Recurse -Force
        Write-Host "Removed $Dest"
    }
    else {
        Get-ChildItem -Path $Dest -File | Remove-Item -Force
        Write-Host "Scripts and logs removed from $Dest"
        Write-Host "Images kept in $Dest\daily (delete manually or use -RemoveImages)"
    }
}

Write-Host "Done. The current wallpaper stays as it is."
