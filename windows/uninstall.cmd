@echo off
rem Bing Daily Wallpaper - double-click to uninstall
rem Optional: uninstall.cmd -RemoveImages
rem The uninstaller may delete this file too. The script is one block and ends
rem with "(goto) 2>nul", so cmd.exe never reads this file again after it is gone.
cd /d "%TEMP%"
(
    "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0BingWallpaper-Uninstall-script.ps1" %*
    rem Success only for exit code exactly 0 (PowerShell can return negative codes)
    if not errorlevel 1 if errorlevel 0 (
        echo.
        pause
        (goto) 2>nul & exit /b 0
    )
    echo.
    echo Uninstall FAILED. See the error message above.
    echo.
    pause
    (goto) 2>nul & exit /b 1
)
