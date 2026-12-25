@echo off
setlocal
cd /d "%~dp0"
set "SDK=.sdk\flutter\bin\flutter.bat"
if not exist "%SDK%" set "SDK=flutter"
echo Debber - Une fois le serveur pret, ouvrir http://127.0.0.1:7370/ dans votre navigateur habituel.
call "%SDK%" run -d web-server --web-hostname 127.0.0.1 --web-port 7370 --release --no-web-resources-cdn
if errorlevel 1 pause
