@echo off
title Abrindo o plano no JMeter
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\abrir-plano.ps1"
if errorlevel 1 pause
