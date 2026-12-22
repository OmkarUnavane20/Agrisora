@echo off
title Agrisora - Backend Server
echo ========================================================
echo   Starting Agrisora Backend Server (with Auto USB Bridge)
echo ========================================================
echo.
if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" (
    for /f "tokens=1,2" %%a in ('"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" devices ^| findstr /R "device$"') do (
        echo %%a | findstr /B "emulator-" >nul || (
            echo Forwarding USB port 5000 for %%a...
            "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" -s %%a reverse tcp:5000 tcp:5000 >nul 2>&1
        )
    )
)
cd /d "%~dp0backend"
if exist "venv\Scripts\python.exe" (
    venv\Scripts\python.exe app.py
) else (
    python app.py
)
pause
