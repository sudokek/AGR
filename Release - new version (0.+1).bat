@echo off
rem Puts a new version out: 0.25 becomes 0.26.
rem It says what goes out and asks before it does anything.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "tools\release.ps1" -Kind big %*
set RESULT=%ERRORLEVEL%
if "%~1"=="" pause
exit /b %RESULT%
