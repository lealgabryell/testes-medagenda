@echo off
title Publicar jmeter/ no GitHub
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\publicar.ps1"
pause
