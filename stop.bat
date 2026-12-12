@echo off
rem Stops the local Orchidia stack. Your data is kept; start.bat brings it back.
cd /d "%~dp0"
docker compose down
pause
