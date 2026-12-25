@echo off
setlocal
cd /d "%~dp0"
set "SDK=.sdk\flutter\bin\flutter.bat"
if not exist "%SDK%" set "SDK=flutter"
call "%SDK%" run -d chrome --release --no-web-resources-cdn
if errorlevel 1 pause
