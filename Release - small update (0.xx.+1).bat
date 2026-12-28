@echo off
rem Puts a small update out: 0.25 becomes 0.25.1. For small things only, that no race depends on.
rem It says what goes out and asks before it does anything.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release.ps1" -Kind small %*
set RESULT=%ERRORLEVEL%
if "%~1"=="" pause
exit /b %RESULT%
