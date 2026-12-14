@echo off
setlocal EnableExtensions
title BitLeveling - connect Claude to Roblox Studio
cd /d "%~dp0"

echo.
echo  ==========================================================
echo    BitLeveling: let Claude work in your Roblox Studio
echo  ==========================================================
echo.

rem ---- 1. install the BitLeveling Studio plugin ----------------------------
set "PLUGIN="
if exist "2_StudioPlugin\BitLevelingStudio.rbxmx" set "PLUGIN=2_StudioPlugin\BitLevelingStudio.rbxmx"
if not defined PLUGIN if exist "build\BitLevelingStudio.rbxmx" set "PLUGIN=build\BitLevelingStudio.rbxmx"
if not defined PLUGIN goto noplugin
if not exist "%LOCALAPPDATA%\Roblox\Plugins" mkdir "%LOCALAPPDATA%\Roblox\Plugins"
copy /y "%PLUGIN%" "%LOCALAPPDATA%\Roblox\Plugins\BitLevelingStudio.rbxmx" >nul
echo  [ok] Studio plugin installed. If Studio was open, close and reopen it.
goto findpy
:noplugin
echo  [!!] BitLevelingStudio.rbxmx is not next to this file.
echo       Run this from the unzipped BitLeveling folder.

rem ---- 2. find Python (the link is a small Python script) ------------------
:findpy
set "PYEXE="
set "PYARG="
py -3 --version >nul 2>nul
if not errorlevel 1 (set "PYEXE=py" & set "PYARG=-3" & goto havepy)
python --version >nul 2>nul
if not errorlevel 1 (set "PYEXE=python" & goto havepy)
if exist "%LOCALAPPDATA%\Programs\Python\Python312\python.exe" (set "PYEXE=%LOCALAPPDATA%\Programs\Python\Python312\python.exe" & goto havepy)
if defined TRIED goto nopy
set "TRIED=1"
echo  Python is not installed. Installing it once with winget, please wait...
winget install -e --id Python.Python.3.12 --scope user --accept-package-agreements --accept-source-agreements
goto findpy
:nopy
echo  [!!] Could not find or install Python.
echo       Install it from python.org (tick "Add python.exe to PATH"), then run this again.
pause
exit /b 1
:havepy
echo  [ok] Python found.

rem ---- 3. start the Studio link -------------------------------------------
set "BRIDGE=%~dp0tools\studio_bridge\bridge.py"
if exist "%BRIDGE%" goto startlink
echo  [!!] tools\studio_bridge\bridge.py is missing from this folder.
pause
exit /b 1
:startlink
start "BitLeveling Studio link - keep this open" cmd /k ""%PYEXE%" %PYARG% "%BRIDGE%" serve"
echo  [ok] Studio link started in its own window. Keep that window open.

rem ---- 4. what to do next -------------------------------------------------
echo %CD%| clip
echo.
echo  NOW DO THESE 3 STEPS:
echo.
echo   1. Roblox Studio: open 1_Play\BitLeveling.rbxlx
echo      Then Plugins tab ^> BitLeveling ^> BRIDGE ^> Connect.
echo      If Studio asks to let the plugin reach 127.0.0.1, click Allow.
echo.
echo   2. Claude desktop app (same account as the chat):
echo      Settings ^> Claude Code ^> Remote Control. Turn it on and add this folder:
echo         %CD%
echo      The path is already copied, so you can just paste it.
echo.
echo   3. In the chat, tell Claude "connected", then approve the request that pops up.
echo.
echo  Keep Studio, the link window and the Claude app open while Claude works.
echo.
pause
