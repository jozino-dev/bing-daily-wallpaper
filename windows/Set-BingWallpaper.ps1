# Bing Daily Wallpaper
# Script and log: same directory
# Images: .\daily
# Example: 20261025_OHR.MaligneFest_ROW1322674228_UHD.jpg
# Windows PowerShell 5.1

$ErrorActionPreference = "Stop"

# ==========================================
# CONFIGURATION
# ==========================================

$Market = "sk-SK"

$SetDesktopWallpaper = $true
$SetLockScreenWallpaper = $true

# Automatically detect script directory
$RootFolder = $PSScriptRoot
$ImageFolder = Join-Path $RootFolder "daily"
$LogFile = Join-Path $RootFolder "wallpaper.log"

New-Item -ItemType Directory -Path $ImageFolder -Force | Out-Null

# ==========================================
# LOGGING
# ==========================================

function Write-Log {
    param([string]$Message)

    $Time = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Add-Content -Path $LogFile -Value "$Time - $Message"
}

# ==========================================
# IMAGE VALIDATION
# ==========================================

Add-Type -AssemblyName System.Drawing

function Test-ImageResolution {
    param(
        [string]$Path,
        [string]$Resolution
    )

    $Bitmap = $null

    try {
        $Bitmap = [System.Drawing.Image]::FromFile($Path)

        $Width = $Bitmap.Width
        $Height = $Bitmap.Height

        if ($Resolution -eq "UHD") {
            return ($Width -ge 3840 -and $Height -ge 2160)
        }

        if ($Resolution -eq "FHD") {
            return ($Width -eq 1920 -and $Height -eq 1080)
        }

        return $false
    }
    catch {
        return $false
    }
    finally {
        if ($null -ne $Bitmap) {
            $Bitmap.Dispose()
        }
    }
}

# ==========================================
# DOWNLOAD BING WALLPAPER
# ==========================================

function Get-BingWallpaper {

    $Api = "https://www.bing.com/HPImageArchive.aspx?format=js&idx=0&n=1&mkt=$Market"

    $Data = Invoke-RestMethod -Uri $Api -TimeoutSec 30
    $Image = $Data.images[0]

    if (-not $Image.urlbase) {
        throw "Bing API returned no image URL"
    }

    $Date = $Image.startdate

    # Extract original Bing image ID
    $OriginalName = [regex]::Match(
        $Image.urlbase,
        '(?:\?|&)id=([^&]+)'
    ).Groups[1].Value

    if (-not $OriginalName) {
        throw "Unable to extract Bing image ID"
    }

    $OriginalName = [uri]::UnescapeDataString($OriginalName)
    $OriginalName = $OriginalName -replace '[^\w.-]', '_'

    $BaseUrl = "https://www.bing.com" + $Image.urlbase

    $Variants = @(
        @{
            Suffix = "UHD"
            Url = "${BaseUrl}_UHD.jpg"
        },
        @{
            Suffix = "FHD"
            Url = "${BaseUrl}_1920x1080.jpg"
        }
    )

    foreach ($Variant in $Variants) {

        $Suffix = $Variant.Suffix
        $FileName = "${Date}_${OriginalName}_${Suffix}.jpg"
        $Candidate = Join-Path $ImageFolder $FileName

        # Use existing image if valid
        if (Test-Path $Candidate) {
            if (Test-ImageResolution -Path $Candidate -Resolution $Suffix) {
                Write-Log "Using cached ${Suffix}: $Candidate"
                return $Candidate
            }
        }

        $TempFile = Join-Path $ImageFolder (
            [guid]::NewGuid().ToString() + ".tmp"
        )

        try {
            Invoke-WebRequest `
                -Uri $Variant.Url `
                -OutFile $TempFile `
                -TimeoutSec 60 `
                -UseBasicParsing

            if (-not (Test-ImageResolution -Path $TempFile -Resolution $Suffix)) {
                throw "Unexpected image resolution"
            }

            Move-Item -Path $TempFile -Destination $Candidate -Force

            Write-Log "Downloaded ${Suffix}: $Candidate"

            return $Candidate
        }
        catch {
            Write-Log "Download failed for ${Suffix}: $($_.Exception.Message)"
        }
        finally {
            Remove-Item $TempFile -Force -ErrorAction SilentlyContinue
        }
    }

    throw "Unable to download Bing wallpaper"
}

# ==========================================
# DESKTOP WALLPAPER
# ==========================================

function Set-DesktopWallpaper {
    param([string]$ImagePath)

    if (-not ("Wallpaper.Native" -as [type])) {
        Add-Type @"
using System;
using System.Runtime.InteropServices;

namespace Wallpaper {
    public class Native {
        [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        public static extern bool SystemParametersInfo(
            int action,
            int param,
            string value,
            int flags
        );
    }
}
"@
    }

    # Wallpaper style: Fill
    $Desktop = "HKCU:\Control Panel\Desktop"

    Set-ItemProperty -Path $Desktop -Name WallpaperStyle -Value "10"
    Set-ItemProperty -Path $Desktop -Name TileWallpaper -Value "0"

    $Result = [Wallpaper.Native]::SystemParametersInfo(
        20, 0, $ImagePath, 3
    )

    if (-not $Result) {
        $Code = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
        throw "Desktop wallpaper update failed. Win32 error: $Code"
    }

    Write-Log "Desktop wallpaper applied: $ImagePath"
}

# ==========================================
# LOCK SCREEN WALLPAPER
# ==========================================

function Set-LockScreenWallpaper {
    param([string]$ImagePath)

    # Check managed Windows policy
    $PolicyPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Personalization"

    $Policy = Get-ItemProperty `
        -Path $PolicyPath `
        -ErrorAction SilentlyContinue

    if ($Policy.NoChangingLockScreen -eq 1) {
        Write-Log "Lock Screen skipped: blocked by Windows policy."
        return
    }

    # WinRT LockScreen API requires StorageFile
    # and an asynchronous operation.
    # The implementation below uses a PowerShell
    # WinRT helper supported by Windows PowerShell 5.1.

    try {
        Add-Type -AssemblyName System.Runtime.WindowsRuntime

        $StorageFileType = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
        $LockScreenType = [Windows.System.UserProfile.LockScreen, Windows.System.UserProfile, ContentType = WindowsRuntime]

        # WinRT async operations require a compatible
        # execution environment. Do not report success
        # unless the operation actually completes.
        $Operation = $StorageFileType::GetFileFromPathAsync($ImagePath)

        $AsTaskMethod = [System.WindowsRuntimeSystemExtensions].GetMethods() |
            Where-Object {
                $_.Name -eq "AsTask" -and
                $_.IsGenericMethodDefinition -and
                $_.GetParameters().Count -eq 1
            } |
            Select-Object -First 1

        if (-not $AsTaskMethod) {
            throw "WinRT AsTask helper unavailable"
        }

        $StorageFile = $AsTaskMethod.MakeGenericMethod(
            $StorageFileType
        ).Invoke($null, @($Operation)).GetAwaiter().GetResult()

        $SetOperation = $LockScreenType::SetImageFileAsync($StorageFile)

        $VoidAsTask = [System.WindowsRuntimeSystemExtensions].GetMethods() |
            Where-Object {
                $_.Name -eq "AsTask" -and
                -not $_.IsGenericMethodDefinition -and
                $_.GetParameters().Count -eq 1
            } |
            Select-Object -First 1

        if (-not $VoidAsTask) {
            throw "WinRT async action helper unavailable"
        }

        $VoidAsTask.Invoke($null, @($SetOperation)).
            GetAwaiter().GetResult()

        Write-Log "Lock Screen wallpaper applied: $ImagePath"
    }
    catch {
        Write-Log "Lock Screen update failed: $($_.Exception.Message)"
    }
}

# ==========================================
# MAIN
# ==========================================

try {
    Write-Log "Starting Bing wallpaper update"

    if (-not $SetDesktopWallpaper -and -not $SetLockScreenWallpaper) {
        Write-Log "Both wallpaper options are disabled"
        exit 0
    }

    # Download once, reuse for both wallpapers
    $WallpaperFile = Get-BingWallpaper

    if ($SetDesktopWallpaper) {
        try {
            Set-DesktopWallpaper -ImagePath $WallpaperFile
        }
        catch {
            Write-Log "Desktop ERROR: $($_.Exception.Message)"
        }
    }

    if ($SetLockScreenWallpaper) {
        Set-LockScreenWallpaper -ImagePath $WallpaperFile
    }

    Write-Log "Bing wallpaper update finished"
}
catch {
    Write-Log "ERROR: $($_.Exception.Message)"
    exit 1
}