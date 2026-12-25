@echo off
rem Shows the racers the paths that players took. Fetches the ghosts from the server into
rem the ghosts folder of the project, writes the paths to data\paths, and lets the racers
rem practise all the maps again. Run it before a build, whenever there are new ghosts.
rem
rem "Learn from ghosts.bat" local   leaves the server alone and takes what is here.
rem
rem It reaches the server as "vps", from the SSH settings of this computer.
setlocal
cd /d "%~dp0.."
set "GODOT=%~dp0..\..\Godot\Binaries\Godot_v4.9-dev1_win64_console.exe"
if not exist ghosts mkdir ghosts
if not exist ghosts\.gdignore type nul > ghosts\.gdignore
if "%~1"=="local" goto learn
ssh -o BatchMode=yes -o ConnectTimeout=10 vps "sudo tar -C /srv/ftp/games/agr_server -cf - ghosts" > ghosts\new.tar
if errorlevel 1 (
    del ghosts\new.tar
    echo Couldn't get the ghosts from the server.
    exit /b 1
)
tar -xf ghosts\new.tar --strip-components 1 -C ghosts
del ghosts\new.tar
:learn
"%GODOT%" --headless --path . --script tools/learn_paths.gd
if errorlevel 1 exit /b 1
"%GODOT%" --headless --audio-driver Dummy --fixed-fps 120 --path . --script tools/teach_racers.gd
