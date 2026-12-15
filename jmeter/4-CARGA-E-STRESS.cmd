@echo off
title MedAgenda - carga e stress (JMeter)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\4-carga-e-stress.ps1"
pause
