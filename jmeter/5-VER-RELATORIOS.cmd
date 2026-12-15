@echo off
title Relatorios JMeter - http://localhost:8099
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\servir-relatorios.ps1"
pause
