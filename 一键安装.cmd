@echo off
chcp 65001 >nul
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-DeepSeek-Harness.ps1"
if errorlevel 1 pause
