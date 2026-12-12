@echo off
rem Starts Orchidia on this PC without Docker (uses the Go, Node.js and PostgreSQL installed here).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0start-local.ps1"
