@echo off
rem Builds the game in the Builds folder: a folder to play from and a .zip of it to
rem send. Each build gets the next number (0.1, 0.2, 0.3 ...), so older ones are
rem never overwritten.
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
for %%F in (Builds\0.*.exe Builds\0.*.zip) do for %%G in ("%%~nF") do (
    set "PART=%%~xG"
    set "PART=!PART:~1!"
    if !PART! gtr !LAST! set LAST=!PART!
)
set /a NEXT=LAST+1
set "NAME=AGR 0.%NEXT%"
if exist "Builds\%NAME%" (
    echo There is already a folder called Builds\%NAME%, but no .zip of it.
    echo Rename or remove it, then try again.
    if not "%1"=="quiet" pause
    exit /b 1
)
mkdir "Builds\%NAME%"
echo Building %NAME% ...
rem The game's files go beside the .exe as normal folders, not in one big pack.
"%GODOT%" --headless --path . --export-release "Windows" "Builds\%NAME%\AGR.exe" > Builds\last_export.log 2>&1
if exist "Builds\%NAME%\AGR.pck" del "Builds\%NAME%\AGR.pck"
"%GODOT%" --headless --path . --export-pack "Windows" "Builds\%NAME%\files.zip" >> Builds\last_export.log 2>&1
if exist "Builds\%NAME%\files.zip" (
    powershell -NoProfile -Command "Expand-Archive -Path 'Builds\%NAME%\files.zip' -DestinationPath 'Builds\%NAME%'"
    del "Builds\%NAME%\files.zip"
)
if not exist "Builds\%NAME%\project.binary" (
    echo That didn't work. Builds\last_export.log says why.
    if not "%1"=="quiet" pause
    exit /b 1
)
powershell -NoProfile -Command "Compress-Archive -Path 'Builds\%NAME%' -DestinationPath 'Builds\0.%NEXT%.zip'"
if not exist "Builds\0.%NEXT%.zip" (
    echo The game is in Builds\%NAME%, but making the .zip didn't work.
    if not "%1"=="quiet" pause
    exit /b 1
)
echo Done: Builds\0.%NEXT%.zip
if not "%1"=="quiet" pause
