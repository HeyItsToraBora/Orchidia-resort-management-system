@echo off
rem Prints the sign-in codes the API "emailed". Local previews print codes instead of sending email.
cd /d "%~dp0"
if exist ".local\api.log" (
  findstr /C:"sign-in code is" ".local\api.log"
) else (
  docker compose logs --no-log-prefix api | findstr /C:"sign-in code is"
)
pause
