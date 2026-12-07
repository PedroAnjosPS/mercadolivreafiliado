@echo off
rem Abre o Assistente de ofertas da ConecFerta (dois cliques neste arquivo).
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\assistente.ps1"
pause
