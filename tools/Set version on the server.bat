@echo off
rem Tells the server that the newest build in the Builds folder is the version to have. From
rem then on nobody gets on it with another one, or with files that were changed. Whoever is
rem racing at that moment finishes the race first. Run it once the .zip is on GitHub, as
rem that is where the game gets its updates.
rem
rem It reaches the server as "vps", from the SSH settings of this computer.
setlocal enabledelayedexpansion
cd /d "%~dp0.."
set "GODOT=%~dp0..\..\Godot\Binaries\Godot_v4.9-dev1_win64_console.exe"
set LAST=0
for %%F in (Builds\0.*.zip) do for %%G in ("%%~nF") do (
    set "PART=%%~xG"
    set "PART=!PART:~1!"
    if !PART! gtr !LAST! set LAST=!PART!
)
if not exist "Builds\SCRAMJET 0.%LAST%\data.pak" (
    echo There is no build in Builds\SCRAMJET 0.%LAST%.
    exit /b 1
)
"%GODOT%" --headless --path . --script tools/build_sum.gd -- "Builds/SCRAMJET 0.%LAST%" "%TEMP%\agr_newest.json"
if errorlevel 1 exit /b 1
type "%TEMP%\agr_newest.json" | ssh -o BatchMode=yes -o ConnectTimeout=10 vps "sudo sh -c 'cd /var/lib/agr-server/ && cat > newest.new && chown --reference=. newest.new && mv newest.new newest.json'"
if errorlevel 1 (
    echo That didn't reach the server, so it still wants the version it had.
    exit /b 1
)
del "%TEMP%\agr_newest.json"
echo The server wants 0.%LAST% now.
