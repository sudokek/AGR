@echo off
rem Tells the server that the newest build in the Builds folder is the version to have. From
rem then on nobody gets on it with another one, or with files that were changed. Only those
rem that differ in the third number (0.25 and 0.25.1) can still race each other. Whoever is
rem racing at that moment finishes the race first. Run it once the .zip is on GitHub, as
rem that is where the game gets its updates.
rem
rem It reaches the server as "vps", from the SSH settings of this computer.
setlocal enabledelayedexpansion
cd /d "%~dp0.."
set "GODOT=%~dp0..\..\Godot\Binaries\Godot_v4.9-dev1_win64_console.exe"
set LAST=0
rem A third number, as in 0.25.1, counts as well.
for %%F in (Builds\0.*.zip) do for /f "tokens=2,3 delims=." %%G in ("%%~nF") do (
    set "SMALL=%%H"
    if not defined SMALL set SMALL=0
    set /a PART=%%G*1000+SMALL
    if !PART! gtr !LAST! set LAST=!PART!
)
set /a BIG=LAST/1000, SMALL=LAST%%1000
set "NUMBER=0.%BIG%"
if %SMALL% gtr 0 set "NUMBER=0.%BIG%.%SMALL%"
if not exist "Builds\SCRAMJET %NUMBER%\data.pak" (
    echo There is no build in Builds\SCRAMJET %NUMBER%.
    exit /b 1
)
rem What it wants so far: 0.25 may stay on when it gets 0.25.1.
ssh -o BatchMode=yes -o ConnectTimeout=10 vps "sudo cat /var/lib/agr-server/newest.json" > "%TEMP%\agr_newest.json"
"%GODOT%" --headless --path . --script tools/build_sum.gd -- "Builds/SCRAMJET %NUMBER%" "%TEMP%\agr_newest.json"
if errorlevel 1 exit /b 1
type "%TEMP%\agr_newest.json" | ssh -o BatchMode=yes -o ConnectTimeout=10 vps "sudo sh -c 'cd /var/lib/agr-server/ && cat > newest.new && chown --reference=. newest.new && mv newest.new newest.json'"
if errorlevel 1 (
    echo That didn't reach the server, so it still wants the version it had.
    exit /b 1
)
del "%TEMP%\agr_newest.json"
echo The server wants %NUMBER% now.
