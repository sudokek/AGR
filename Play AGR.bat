@echo off
rem Starts AGR. Needs Godot in the Godot folder next to this one.
set "GODOT=%~dp0..\Godot\Binaries\Godot_v4.9-dev1_win64.exe"
if not exist "%GODOT%" (
    echo Can't find Godot at "%GODOT%"
    pause
    exit /b 1
)
start "" "%GODOT%" --path "%~dp0." %*
