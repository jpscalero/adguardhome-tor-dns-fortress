@echo off
setlocal EnableExtensions
title Fortaleza DNS - Instalacion en un paso
cd /d "%~dp0"

fltmc filters >nul 2>&1
if errorlevel 1 (
  echo.
  echo Se necesitan permisos de administrador.
  echo Acepta el aviso de Windows que va a aparecer.
  powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)

echo ============================================================
echo    FORTALEZA DNS - INSTALACION EN UN PASO
echo ============================================================
echo.
echo Este instalador hace todo solo:
echo   1. Descarga AdGuard Home, Tor y GoodbyeDPI.
echo   2. Crea el usuario del panel sin abrir el navegador.
echo   3. Aplica la fortaleza DNS.
echo   4. Instala los servicios.
echo   5. Pregunta si quieres Snort (opcional).
echo   6. Comprueba el resultado.
echo.
echo No cierres esta ventana. Puede tardar entre 10 y 30 minutos.
echo.
pause

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\instalar-todo.ps1" %*
set "RC=%ERRORLEVEL%"

echo.
if not "%RC%"=="0" (
  echo La instalacion termino con avisos. Revisa el mensaje de arriba.
  echo Puedes volver a ejecutar INSTALAR-TODO.cmd; no rompe nada.
) else (
  echo Todo listo. Abre el panel para ver el estado.
)
echo.
start "" "http://127.0.0.1:3000"
pause
exit /b %RC%
