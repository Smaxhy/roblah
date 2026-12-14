@echo off
setlocal
cd /d "%~dp0"
title BitLeveling - Claude in Roblox Studio

if exist "studio-mcp.json" if exist "TASK.md" goto studio
echo  This file is running from inside the zip, so it can't see its other files.
echo  Right-click Claude-Studio.zip ^> Extract All, open the extracted folder,
echo  and double-click Start-Claude.cmd there.
pause
exit /b 1

:studio

if exist "%LOCALAPPDATA%\Roblox\mcp.bat" goto git
echo  Roblox Studio's AI link is off.
echo  Open Roblox Studio, then Assistant Settings ^> MCP Servers ^> turn on Studio as MCP server.
echo  Then run this file again.
pause
exit /b 1

:git
where git >nul 2>nul
if not errorlevel 1 goto claude
if exist "%ProgramFiles%\Git\cmd\git.exe" goto claude
echo  Claude needs Git for Windows. Installing it once with winget...
winget install -e --id Git.Git --accept-package-agreements --accept-source-agreements
set "PATH=%ProgramFiles%\Git\cmd;%PATH%"

:claude
where claude >nul 2>nul
if not errorlevel 1 goto run
set "PATH=%USERPROFILE%\.local\bin;%PATH%"
where claude >nul 2>nul
if not errorlevel 1 goto run
echo  Installing Claude Code once, with the official installer from claude.ai...
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://claude.ai/install.ps1 | iex"
where claude >nul 2>nul
if not errorlevel 1 goto run
echo  Claude Code was installed but this window can't see it yet.
echo  Close this window and double-click Start-Claude.cmd again.
pause
exit /b 1

:run
echo.
echo  Starting Claude, connected to your open Roblox Studio.
echo  The first time, it asks you to sign in. Use the same account as your Claude chat.
echo.
claude "Read TASK.md in this folder and do the BitLeveling task in my open Roblox Studio through the Roblox_Studio MCP tools." --mcp-config studio-mcp.json
pause
