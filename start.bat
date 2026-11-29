@echo off
title Voice Studio
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0setup.ps1"
if errorlevel 1 (
  echo.
  echo Voice Studio stopped or could not start. Read the message above.
)
pause
