@echo off
rem Starts the whole Orchidia stack locally with Docker: database, API, admin portal, mobile preview.
cd /d "%~dp0"

where docker >nul 2>nul
if errorlevel 1 (
  echo Docker Desktop is not installed. Opening the download page...
  start "" https://www.docker.com/products/docker-desktop/
  pause
  exit /b 1
)
docker info >nul 2>nul
if errorlevel 1 (
  echo Docker Desktop is installed but not running.
  echo Start Docker Desktop, wait until it says "Engine running", then run start.bat again.
  pause
  exit /b 1
)

echo Building and starting Orchidia. The first run downloads and builds everything and can take 5-10 minutes...
docker compose up -d --build
if errorlevel 1 (
  echo Something failed while starting. Scroll up for the error.
  pause
  exit /b 1
)

echo Waiting for the API...
:wait
curl -s http://localhost:8080/api/v1/health | find "ok" >nul
if errorlevel 1 (
  timeout /t 2 >nul
  goto wait
)

echo.
docker compose logs --no-log-prefix seed
echo.
echo Admin portal:        http://localhost:5173
echo Mobile app preview:  http://localhost:8081  (the first load compiles the app, give it a minute)
echo Email sign-in codes: run show-codes.bat
echo To stop everything:  run stop.bat
start "" http://localhost:5173
start "" http://localhost:8081
pause
