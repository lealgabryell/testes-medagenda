@echo off
title Parte D - 1-smoke
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\1-smoke.ps1"
echo.
echo Concluido. Pode fechar esta janela.
pause
