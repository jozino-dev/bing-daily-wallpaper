@echo off
rem Bing Daily Wallpaper - double-click to uninstall
rem Optional: uninstall.cmd -RemoveImages
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0BingWallpaper-Uninstall-script.ps1" %*
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" (
    echo.
    echo Uninstall FAILED. See the error message above.
)
echo.
pause
exit /b %RC%
