@echo off
cd /d "%~dp0"
title BitLeveling - Claude in Roblox Studio
if exist "start-claude.ps1" goto run
echo.
echo   This file is running from inside the zip, so it can't see its other files.
echo   Right-click Claude-Studio.zip ^> Extract All, open the extracted folder,
echo   and double-click Start-Claude.cmd there.
echo.
cmd /k
exit /b
:run
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0start-claude.ps1"
echo.
echo   This window stays open. If something went wrong, send Claude a screenshot of it.
echo.
cmd /k
