@echo off
rem ============================================================================
rem Lanzador del generador de trafico senuelo.
rem Igual que start_ai_guard.cmd: rutas absolutas y node portable.
rem ============================================================================
setlocal

for %%I in ("%~dp0.") do set "SCRIPT_DIR=%%~fI"
for %%I in ("%~dp0..") do set "PARENT_DIR=%%~fI"

set "FORTRESS_DIR=C:\AdGuardHome"
if exist "%SCRIPT_DIR%\decoy_dns.js" (
  set "FORTRESS_DIR=%SCRIPT_DIR%"
) else if exist "%PARENT_DIR%\scripts\decoy_dns.js" (
  set "FORTRESS_DIR=%PARENT_DIR%"
)

set "NODE_EXE=%FORTRESS_DIR%\node\node.exe"
if not exist "%NODE_EXE%" if exist "%ProgramFiles%\nodejs\node.exe" set "NODE_EXE=%ProgramFiles%\nodejs\node.exe"
if not exist "%NODE_EXE%" if exist "%ProgramFiles(x86)%\nodejs\node.exe" set "NODE_EXE=%ProgramFiles(x86)%\nodejs\node.exe"
if not exist "%NODE_EXE%" if exist "%LocalAppData%\Programs\node\node.exe" set "NODE_EXE=%LocalAppData%\Programs\node\node.exe"
if not exist "%NODE_EXE%" (
  echo [ERROR] No se encontro node.exe en rutas confiables ^(%FORTRESS_DIR%\node ni Program Files^).
  exit /b 2
)

set "DECOY_JS=%FORTRESS_DIR%\decoy_dns.js"
if not exist "%DECOY_JS%" set "DECOY_JS=%FORTRESS_DIR%\scripts\decoy_dns.js"

if not exist "%DECOY_JS%" (
  echo [ERROR] No se encontro decoy_dns.js en %FORTRESS_DIR%
  exit /b 2
)

"%NODE_EXE%" "%DECOY_JS%" %*
exit /b %ERRORLEVEL%
