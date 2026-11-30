# Bing Daily Wallpaper - Windows installer
# Installs for the current user only. No administrator rights required.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File .\BingWallpaper-Install-script.ps1

$ErrorActionPreference = "Stop"

$TaskName = "BingDailyWallpaper"
$Source   = $PSScriptRoot
$Dest     = Join-Path $env:LOCALAPPDATA "BingWallpaper"
$Files    = @(
    "Set-BingWallpaper.ps1",
    "Run-BingWallpaper.vbs",
    "uninstall.cmd",
    "BingWallpaper-Uninstall-script.ps1"
)
$User     = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name

# Files from older versions that are no longer used (removed on upgrade)
$Obsolete = @()

# Version of this package (VERSION in the repository root) and of the installed copy
$VersionFile = Join-Path (Split-Path $Source -Parent) "VERSION"
if (-not (Test-Path $VersionFile)) {
    throw "Missing file: $VersionFile (run install.cmd from the extracted ZIP)"
}
$NewVersion = (Get-Content -Path $VersionFile -TotalCount 1).Trim()

$InstalledVersionFile = Join-Path $Dest "VERSION"
$OldVersion = $null
if (Test-Path $InstalledVersionFile) {
    $OldVersion = (Get-Content -Path $InstalledVersionFile -TotalCount 1).Trim()
}
elseif (Test-Path (Join-Path $Dest "Set-BingWallpaper.ps1")) {
    $OldVersion = "1.3.1 or older"
}

if ($OldVersion -eq $NewVersion) {
    Write-Host "Reinstalling Bing Daily Wallpaper $NewVersion for $User"
}
elseif ($OldVersion) {
    Write-Host "Upgrading Bing Daily Wallpaper from $OldVersion to $NewVersion for $User"
}
else {
    Write-Host "Installing Bing Daily Wallpaper $NewVersion for $User"
}

# 1. Copy scripts
New-Item -ItemType Directory -Path $Dest -Force | Out-Null

foreach ($File in $Obsolete) {
    $Old = Join-Path $Dest $File
    if (Test-Path $Old) {
        Remove-Item -Path $Old -Force
        Write-Host "Removed obsolete file: $File"
    }
}

foreach ($File in $Files) {
    $From = Join-Path $Source $File
    if (-not (Test-Path $From)) {
        throw "Missing file: $From (run install.cmd from the 'windows' folder)"
    }
    Copy-Item -Path $From -Destination $Dest -Force
    # Remove the "downloaded from internet" mark
    Unblock-File -Path (Join-Path $Dest $File)
}

Copy-Item -Path $VersionFile -Destination $InstalledVersionFile -Force

Write-Host "Scripts copied to $Dest"

# 2. Scheduled task: at logon (+10 s) and at session unlock
$Launcher = Join-Path $Dest "Run-BingWallpaper.vbs"

$Action = New-ScheduledTaskAction `
    -Execute "wscript.exe" `
    -Argument "`"$Launcher`""

$LogonTrigger = New-ScheduledTaskTrigger -AtLogOn -User $User
$LogonTrigger.Delay = "PT10S"

$StateClass = Get-CimClass `
    -Namespace "Root/Microsoft/Windows/TaskScheduler" `
    -ClassName "MSFT_TaskSessionStateChangeTrigger"
$UnlockTrigger = New-CimInstance -CimClass $StateClass -ClientOnly
$UnlockTrigger.StateChange = 8   # TASK_SESSION_UNLOCK
$UnlockTrigger.UserId = $User
$UnlockTrigger.Enabled = $true

$Principal = New-ScheduledTaskPrincipal `
    -UserId $User `
    -LogonType Interactive `
    -RunLevel Limited

$Settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -MultipleInstances IgnoreNew `
    -ExecutionTimeLimit (New-TimeSpan -Minutes 10)

Register-ScheduledTask `
    -TaskName $TaskName `
    -Description "Sets the daily Bing image as desktop wallpaper (at logon and unlock)." `
    -Action $Action `
    -Trigger @($LogonTrigger, $UnlockTrigger) `
    -Principal $Principal `
    -Settings $Settings `
    -Force | Out-Null

Write-Host "Scheduled task '$TaskName' created"

# 3. Run now
Start-ScheduledTask -TaskName $TaskName
Write-Host "Wallpaper update started. Log: $Dest\wallpaper.log"
Write-Host ""
Write-Host "Done. Installed version: $NewVersion"
Write-Host "You can delete the downloaded folder."
Write-Host "To uninstall the application later, run uninstall.cmd in this folder:"
Write-Host "  $Dest"
