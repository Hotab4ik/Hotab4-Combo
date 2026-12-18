@echo off
setlocal
set "PS=%USERPROFILE%\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe"
if not exist "%PS%" set "PS=pwsh.exe"
"%PS%" -NoProfile -File "%~dp0Update.ps1"
pause
