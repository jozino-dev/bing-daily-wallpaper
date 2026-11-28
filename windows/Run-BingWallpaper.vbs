Option Explicit

Dim shell, fso, scriptDir, psScript, command

Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

' Directory containing this VBS file
scriptDir = fso.GetParentFolderName(WScript.ScriptFullName)

' PowerShell script in the same directory
psScript = fso.BuildPath(scriptDir, "Set-BingWallpaper.ps1")

' Run PowerShell silently
command = "powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File """ & psScript & """"

shell.Run command, 0, False