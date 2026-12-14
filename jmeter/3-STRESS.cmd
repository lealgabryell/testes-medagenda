@echo off
title Parte D - 3-stress
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\3-stress.ps1"
echo.
echo Concluido. Pode fechar esta janela.
pause
