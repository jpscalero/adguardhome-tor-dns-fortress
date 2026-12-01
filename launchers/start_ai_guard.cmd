@echo off
rem ============================================================================
rem Lanzador del Centinela AI.
rem Resuelve rutas absolutas y el node portable, para que funcione igual cuando
rem lo arranca el usuario, el watchdog o el Programador de tareas como SYSTEM
rem (SYSTEM no tiene "node" en el PATH).
rem ============================================================================
setlocal

for %%I in ("%~dp0.") do set "SCRIPT_DIR=%%~fI"
for %%I in ("%~dp0..") do set "PARENT_DIR=%%~fI"

set "FORTRESS_DIR=C:\AdGuardHome"
if exist "%SCRIPT_DIR%\ai_dns_guard.js" (
  set "FORTRESS_DIR=%SCRIPT_DIR%"
) else if exist "%PARENT_DIR%\scripts\ai_dns_guard.js" (
  set "FORTRESS_DIR=%PARENT_DIR%"
)

if "%AGH_HOST%"=="" set "AGH_HOST=127.0.0.1"
if "%AGH_PORT%"=="" set "AGH_PORT=3000"

set "NODE_EXE=%FORTRESS_DIR%\node\node.exe"
if not exist "%NODE_EXE%" if exist "%ProgramFiles%\nodejs\node.exe" set "NODE_EXE=%ProgramFiles%\nodejs\node.exe"
if not exist "%NODE_EXE%" if exist "%ProgramFiles(x86)%\nodejs\node.exe" set "NODE_EXE=%ProgramFiles(x86)%\nodejs\node.exe"
if not exist "%NODE_EXE%" if exist "%LocalAppData%\Programs\node\node.exe" set "NODE_EXE=%LocalAppData%\Programs\node\node.exe"
if not exist "%NODE_EXE%" (
  echo [ERROR] No se encontro node.exe en rutas confiables ^(%FORTRESS_DIR%\node ni Program Files^).
  exit /b 2
)

set "GUARD_JS=%FORTRESS_DIR%\ai_dns_guard.js"
if not exist "%GUARD_JS%" set "GUARD_JS=%FORTRESS_DIR%\scripts\ai_dns_guard.js"

if not exist "%GUARD_JS%" (
  echo [ERROR] No se encontro ai_dns_guard.js en %FORTRESS_DIR%
  exit /b 2
)

"%NODE_EXE%" "%GUARD_JS%" %*
exit /b %ERRORLEVEL%
