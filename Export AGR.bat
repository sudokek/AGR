@echo off
rem Builds the game in the Builds folder: a folder to play from and a .zip of it to
rem send. Each build gets the next number (0.1, 0.2, 0.3 ...), so older ones are
rem never overwritten.
rem
rem A small one, with nothing in it that a race depends on, gets a third number (0.25.1):
rem     "Export AGR.bat" small
rem
rem A build looks for a newer one, and gets that by itself. For Steam, or anywhere else that keeps the game up to date, run it as
rem     "Export AGR.bat" noupdates
rem To have it look somewhere else than on GitHub, set UPDATES_FROM to that address first.
rem
rem Next to the .zip goes a .json with every file in it. Both have to be online: with the list,
rem a game that has an older version only gets the files that changed.
rem
rem The three "Release" files next to this do everything: build, upload and tell the server.
rem By hand: when a build is out, run "tools\Set version on the server.bat". From then on nobody gets
rem on the server with another version.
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
rem A third number, as in 0.25.1, counts as well.
for %%F in (Builds\0.*.exe Builds\0.*.zip) do for /f "tokens=2,3 delims=." %%G in ("%%~nF") do (
    set "SMALL=%%H"
    if not defined SMALL set SMALL=0
    set /a PART=%%G*1000+SMALL
    if !PART! gtr !LAST! set LAST=!PART!
)
set /a BIG=LAST/1000, SMALL=LAST%%1000
set KIND=big
for %%A in (%*) do if /i "%%~A"=="small" set KIND=small
if "%KIND%"=="small" (set /a SMALL+=1) else (set /a BIG+=1, SMALL=0)
set "NUMBER=0.%BIG%"
if %SMALL% gtr 0 set "NUMBER=0.%BIG%.%SMALL%"
rem The release files say which number it gets.
if defined RELEASE_NUMBER set "NUMBER=%RELEASE_NUMBER%"
set "NAME=SCRAMJET %NUMBER%"
if exist "Builds\%NAME%" (
    echo There is already a folder called Builds\%NAME%, but no .zip of it.
    echo Rename or remove it, then try again.
    if not "%1"=="quiet" pause
    exit /b 1
)
mkdir "Builds\%NAME%"
set "UPDATES=true"
for %%A in (%*) do if /i "%%~A"=="noupdates" set "UPDATES=false"
set "FROM="
if defined UPDATES_FROM set FROM=, "from": "%UPDATES_FROM%"
> data\build.json echo {"version": "%NUMBER%", "updates": %UPDATES%%FROM%}
echo Building %NAME% ...
rem Every ship's shape is written down first, so the game doesn't have to work it out while it starts.
"%GODOT%" --headless --path . --import > Builds\last_export.log 2>&1
"%GODOT%" --headless --path . --script tools/bake_shapes.gd >> Builds\last_export.log 2>&1
if errorlevel 1 (
    del data\build.json
    echo The ships' shapes couldn't be written down. Builds\last_export.log says why.
    if not "%1"=="quiet" pause
    exit /b 1
)
rem The game's files go beside the .exe as normal folders, not in one big pack.
"%GODOT%" --headless --path . --export-release "Windows" "Builds\%NAME%\SCRAMJET.exe" >> Builds\last_export.log 2>&1
if exist "Builds\%NAME%\SCRAMJET.pck" del "Builds\%NAME%\SCRAMJET.pck"
"%GODOT%" --headless --path . --export-pack "Windows" "Builds\%NAME%\files.zip" >> Builds\last_export.log 2>&1
del data\build.json
if exist "Builds\%NAME%\files.zip" (
    powershell -NoProfile -Command "Expand-Archive -Path 'Builds\%NAME%\files.zip' -DestinationPath 'Builds\%NAME%'"
    del "Builds\%NAME%\files.zip"
)
if not exist "Builds\%NAME%\project.binary" (
    echo That didn't work. Builds\last_export.log says why.
    if not "%1"=="quiet" pause
    exit /b 1
)
rem For a PC where the game stops with a graphics error: the same game on Direct3D 12.
> "Builds\%NAME%\Start with Direct3D 12.bat" (
    echo @echo off
    echo rem Starts SCRAMJET on Direct3D 12 instead of Vulkan. Try this if SCRAMJET.exe stops with a graphics error.
    echo start "" "%%~dp0SCRAMJET.exe" --rendering-driver d3d12
)
rem Looks for a newer version without starting the game, so also when that doesn't start.
copy /y "tools\Check for updates.bat" "Builds\%NAME%\" >nul
rem Opens the folder with the ships, settings, best times and ghosts of whoever is logged in.
copy /y "tools\Saves and replays.lnk" "Builds\%NAME%\" >nul
copy /y "docs\Credits.txt" "Builds\%NAME%\" >nul
rem What is new, for the players. Write it down for each version, the newest one on top.
copy /y "docs\Changelog.txt" "Builds\%NAME%\" >nul
rem Where players put their own songs.
mkdir "Builds\%NAME%\music\menu" "Builds\%NAME%\music\race"
> "Builds\%NAME%\music\menu\Songs for the menus go here.txt" echo Put .mp3, .ogg or .wav files in this folder. They play along with the game's own songs.
> "Builds\%NAME%\music\race\Songs for races go here.txt" echo Put .mp3, .ogg or .wav files in this folder. They play along with the game's own songs, and go round until the race is over.
rem What belongs to this build, so that an update can take away what is no longer in it. The
rem list goes into data.pak with the rest of the data folder.
powershell -NoProfile -Command "$r = (Resolve-Path -LiteralPath 'Builds\%NAME%').Path; $f = Get-ChildItem -LiteralPath $r -Recurse -File -Force | ForEach-Object { $_.FullName.Substring($r.Length + 1) } | Where-Object { $_ -notlike 'data\*' }; @($f) + 'data.pak' | Set-Content -LiteralPath (Join-Path $r 'data\files.txt') -Encoding ascii"
rem The data folder goes into one file.
"%GODOT%" --headless --path . --script tools/pack_data.gd -- "Builds\%NAME%" >> Builds\last_export.log 2>&1
if errorlevel 1 (
    echo The data folder couldn't be packed. Builds\last_export.log says why.
    if not "%1"=="quiet" pause
    exit /b 1
)
powershell -NoProfile -Command "Compress-Archive -Path 'Builds\%NAME%' -DestinationPath 'Builds\%NUMBER%.zip'"
if not exist "Builds\%NUMBER%.zip" (
    echo The game is in Builds\%NAME%, but making the .zip didn't work.
    if not "%1"=="quiet" pause
    exit /b 1
)
python tools\list_files.py "Builds\%NUMBER%.zip"
if errorlevel 1 (
    echo The .zip is there, but not the list of its files, Builds\%NUMBER%.json.
    if not "%1"=="quiet" pause
    exit /b 1
)
echo Done: Builds\%NUMBER%.zip
if not "%1"=="quiet" pause
