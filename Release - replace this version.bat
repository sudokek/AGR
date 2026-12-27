@echo off
rem Replaces the newest version, under the same number (0.25 stays 0.25).
rem It says what goes out and asks before it does anything.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release.ps1" -Kind same %*
set RESULT=%ERRORLEVEL%
if "%~1"=="" pause
exit /b %RESULT%
