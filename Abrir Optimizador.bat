@echo off
title Optimizador PC
:: Quita el bloqueo de "descargado de internet" de los archivos de la app (solo de esta carpeta)
powershell -NoProfile -ExecutionPolicy Bypass -Command "Get-ChildItem -LiteralPath '%~dp0' -Recurse -File | Unblock-File" >nul 2>&1
:: Abre la app (pide permiso de administrador)
start "" powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0src\App.ps1"
