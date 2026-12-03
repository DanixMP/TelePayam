@echo off
setlocal

set "ROOT=%~dp0"
set "BACKEND=%ROOT%backend"
set "FRONTEND=%ROOT%frontend"
set "PYTHON=python"
if not defined TELEPAYAM_API_PORT set "TELEPAYAM_API_PORT=8001"
set "API_ORIGIN=http://127.0.0.1:%TELEPAYAM_API_PORT%"

if exist "%BACKEND%\.venv\pyvenv.cfg" if exist "%BACKEND%\.venv\Scripts\python.exe" set "PYTHON=%BACKEND%\.venv\Scripts\python.exe"

echo Resolving Flutter dependencies...
pushd "%FRONTEND%"
call "%FRONTEND%\flutter.bat" pub get
if errorlevel 1 (
  popd
  echo Flutter dependencies could not be resolved. Check the error above and use Flutter 3.47 or newer.
  exit /b 1
)
popd

"%PYTHON%" --version >nul 2>nul
if errorlevel 1 (
  echo Python was not found. Create backend\.venv or add Python to PATH.
  exit /b 1
)

set "DEBUG=true"
set CORS_ORIGINS=["http://localhost:3000"]

echo Applying backend migrations...
pushd "%BACKEND%"
"%PYTHON%" -m alembic upgrade head
if errorlevel 1 (
  popd
  echo Backend migration failed.
  exit /b 1
)
popd

powershell -NoProfile -NonInteractive -Command "try { $api = Invoke-RestMethod '%API_ORIGIN%/openapi.json' -TimeoutSec 3 } catch { exit 1 }; if (-not $api.components.schemas.ProfileUpdate.properties.banner_preset -or -not $api.components.schemas.MessageOut.properties.my_reaction) { exit 2 }"
if errorlevel 2 (
  echo The backend at %API_ORIGIN% is out of date. Restart it or set TELEPAYAM_API_PORT to a free port.
  exit /b 1
)
if errorlevel 1 (
  echo Starting backend at %API_ORIGIN% ...
  start "University Messenger Backend" /D "%BACKEND%" "%PYTHON%" -m uvicorn app.main:app --reload --host 127.0.0.1 --port %TELEPAYAM_API_PORT%
)
echo Student registration admin panel: %API_ORIGIN%/admin/

where livekit-server >nul 2>nul
if not errorlevel 1 (
  echo Starting LiveKit in development mode at ws://localhost:7880 ...
  start "University Messenger LiveKit" livekit-server --dev --bind 127.0.0.1
) else (
  echo LiveKit server was not found on PATH. Messaging works, but calls need LiveKit on port 7880.
)

echo Starting Flutter frontend in Chrome at http://localhost:3000 ...
start "University Messenger Frontend" /D "%FRONTEND%" "%FRONTEND%\flutter.bat" run --no-pub -d chrome --web-port 3000 --dart-define=API_BASE_URL=%API_ORIGIN%/api/v1

echo Backend and frontend launch commands were started in separate windows.
endlocal
