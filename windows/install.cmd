@echo off
rem Bing Daily Wallpaper - double-click to install for the current user
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0BingWallpaper-Install-script.ps1"
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" (
    echo.
    echo Installation FAILED. See the error message above.
)
echo.
pause
exit /b %RC%
