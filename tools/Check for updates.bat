@echo off
title SCRAMJET: check for updates
cd /d "%~dp0"
echo.
:open
"%SystemRoot%\System32\tasklist.exe" /fi "imagename eq SCRAMJET.exe" /nh 2>nul | "%SystemRoot%\System32\find.exe" /i "SCRAMJET.exe" >nul
if not errorlevel 1 (
    echo SCRAMJET is open. Close it first, then press any key here.
    pause >nul
    goto open
)
rem All of this is one block, as an update may put a new one of these files in this one's place.
(
    start "" /b /wait "%~dp0SCRAMJET.exe" --headless --no-header -- check-for-updates 2>nul
    if errorlevel 20 (
        echo.
        echo Press any key to close this window.
        pause >nul
    ) else if errorlevel 10 (
        echo.
        echo Press any key to start SCRAMJET, or close this window.
        pause >nul
        start "" "%~dp0SCRAMJET.exe"
    ) else if errorlevel 0 (
        echo.
        echo Press any key to close this window.
        pause >nul
    ) else (
        echo That didn't work. You can always get the newest SCRAMJET from https://sudokek.itch.io/scramjet
        echo.
        echo Press any key to close this window.
        pause >nul
    )
    exit
)
