@echo off
set "BASE_DIR=D:\lab_codes\AgenteCLI"
set "BRIDGE_PS1=%BASE_DIR%\bridge.ps1"
set "PORT=8765"

if not exist "%BRIDGE_PS1%" (
    echo File bridge.ps1 non trovato in %BRIDGE_PS1%
    pause
    exit /b 1
)

for /f "tokens=5" %%P in ('netstat -ano -p TCP 2^>nul ^| findstr /R /C:":%PORT% .*LISTENING"') do (
    exit /b 0
)

start "Gemini CLI Bridge (:8765)" powershell.exe -NoExit -ExecutionPolicy Bypass -File "%BRIDGE_PS1%" -Port %PORT% -DefaultCwd "%BASE_DIR%"
exit /b 0