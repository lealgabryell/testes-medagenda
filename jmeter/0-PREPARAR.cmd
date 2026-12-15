@echo off
title Parte D - 0-preparar
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\0-preparar.ps1"
echo.
echo Concluido. Pode fechar esta janela.
pause
