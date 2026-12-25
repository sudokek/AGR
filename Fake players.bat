@echo off
rem Fills the multiplayer server with 31 pretend players. Get on it yourself first.
rem Each has its own connection
rem to the server and its own way of driving. Close this window to send them home.
set "GODOT=%~dp0..\Godot\Binaries\Godot_v4.9-dev1_win64_console.exe"
if not exist "%GODOT%" (
    echo Can't find Godot at "%GODOT%"
    pause
    exit /b 1
)
"%GODOT%" --headless --audio-driver Dummy --path "%~dp0." res://tools/fake_players.tscn -- 31
pause
