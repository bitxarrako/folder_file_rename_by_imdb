@echo off
setlocal
set "carpeta=%~1"
if "%carpeta%"=="" exit /b

:: Ejecutar PowerShell de forma oculta en segundo plano sin mostrar ventanas negras
start "" /b powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "%~dp0motor.ps1" -ruta "%carpeta%"
endlocal
