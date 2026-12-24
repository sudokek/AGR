@echo off
rem Builds the game as one .exe in the Builds folder. Each build gets the next
rem number (0.1, 0.2, 0.3 ...), so older ones are never overwritten.
setlocal enabledelayedexpansion
cd /d "%~dp0"
set "GODOT=%~dp0..\Godot\Binaries\Godot_v4.9-dev1_win64_console.exe"
if not exist "%GODOT%" (
    echo Can't find Godot at "%GODOT%"
    if not "%1"=="quiet" pause
    exit /b 1
)
if not exist Builds mkdir Builds
set LAST=0
for %%F in (Builds\0.*.exe) do for %%G in ("%%~nF") do (
    set "PART=%%~xG"
    set "PART=!PART:~1!"
    if !PART! gtr !LAST! set LAST=!PART!
)
set /a NEXT=LAST+1
set "OUT=Builds\0.%NEXT%.exe"
echo Building %OUT% ...
"%GODOT%" --headless --path . --export-release "Windows" "%OUT%" > Builds\last_export.log 2>&1
if not exist "%OUT%" (
    echo That didn't work. Builds\last_export.log says why.
    if not "%1"=="quiet" pause
    exit /b 1
)
echo Done: %OUT%
if not "%1"=="quiet" pause
