@echo off
title Agrisora - Backend Server
echo ========================================================
echo   Starting Agrisora Backend Server
echo ========================================================
echo.
cd /d "%~dp0backend"
if exist "venv\Scripts\python.exe" (
    venv\Scripts\python.exe app.py
) else (
    python app.py
)
pause
