@echo off
rem ============================================================================
rem Lanzador del puente DNS-over-HTTPS sobre Tor.
rem AdGuard Home habla con 127.0.0.1:5336; el puente sale por 127.0.0.1:9050.
rem ============================================================================
setlocal

for %%I in ("%~dp0.") do set "SCRIPT_DIR=%%~fI"
for %%I in ("%~dp0..") do set "PARENT_DIR=%%~fI"

set "FORTRESS_DIR=C:\AdGuardHome"
if exist "%SCRIPT_DIR%\doh-tor-bridge.js" (
  set "FORTRESS_DIR=%SCRIPT_DIR%"
) else if exist "%PARENT_DIR%\scripts\doh-tor-bridge.js" (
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

set "BRIDGE_JS=%FORTRESS_DIR%\doh-tor-bridge.js"
if not exist "%BRIDGE_JS%" set "BRIDGE_JS=%FORTRESS_DIR%\scripts\doh-tor-bridge.js"

if not exist "%BRIDGE_JS%" (
  echo [ERROR] No se encontro doh-tor-bridge.js en %FORTRESS_DIR%
  exit /b 2
)

"%NODE_EXE%" "%BRIDGE_JS%" %*
exit /b %ERRORLEVEL%
