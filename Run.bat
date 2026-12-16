@echo off
setlocal EnableExtensions

rem Paths here contain parentheses (Messager(Demo)), so variable expansions are
rem kept out of parenthesized blocks: cmd closes such a block at the first ")"
rem and the rest of the expanded path becomes a syntax error.
set "ROOT=%~dp0"
set "BACKEND=%ROOT%backend"
set "FRONTEND=%ROOT%frontend"
set "PYTHON=python"

if not defined TELEPAYAM_API_PORT set "TELEPAYAM_API_PORT=8001"
if not defined TELEPAYAM_WEB_PORT set "TELEPAYAM_WEB_PORT=3000"
set "API_ORIGIN=http://127.0.0.1:%TELEPAYAM_API_PORT%"
rem The Flutter web dev server listens on IPv4 only. "localhost" also resolves to
rem ::1 on some setups (and is tried first there), so every browser URL and
rem probe must use 127.0.0.1 or it hangs before falling back to IPv4.
set "WEB_ORIGIN=http://127.0.0.1:%TELEPAYAM_WEB_PORT%"

if exist "%BACKEND%\.venv\Scripts\python.exe" set "PYTHON=%BACKEND%\.venv\Scripts\python.exe"

echo Resolving Flutter dependencies...
pushd "%FRONTEND%"
call "%FRONTEND%\flutter.bat" pub get
if errorlevel 1 goto flutter_failed
popd

"%PYTHON%" --version >nul 2>nul
if errorlevel 1 set "PYTHON=py"
"%PYTHON%" --version >nul 2>nul
if errorlevel 1 goto python_missing

"%PYTHON%" -c "import fastapi, uvicorn, alembic" >nul 2>nul
if errorlevel 1 goto deps_missing

rem The backend must advertise the port it is actually served on, otherwise
rem absolute media and call URLs point at the wrong origin.
set "DEBUG=true"
set "PUBLIC_BASE_URL=%API_ORIGIN%"
set "CORS_ORIGINS=["http://localhost:%TELEPAYAM_WEB_PORT%","http://127.0.0.1:%TELEPAYAM_WEB_PORT%"]"

echo Applying backend migrations...
pushd "%BACKEND%"
"%PYTHON%" -m alembic upgrade head
if errorlevel 1 goto migration_failed
popd

rem Exit 1 when nothing listens on the API port, 2 when an older backend is
rem answering there. Any other service on the port also fails this check.
powershell -NoProfile -NonInteractive -Command "try { $api = Invoke-RestMethod '%API_ORIGIN%/openapi.json' -TimeoutSec 3 } catch { exit 1 }; if (-not $api.components.schemas.ProfileUpdate.properties.banner_preset -or -not $api.components.schemas.MessageOut.properties.my_reaction) { exit 2 }"
if errorlevel 2 goto api_outdated
if not errorlevel 1 goto backend_running

echo Starting backend at %API_ORIGIN% ...
start "University Messenger Backend" /D "%BACKEND%" cmd /k ""%PYTHON%" -m uvicorn app.main:app --reload --host 127.0.0.1 --port %TELEPAYAM_API_PORT%"

echo Waiting for %API_ORIGIN%/ready ...
powershell -NoProfile -NonInteractive -Command "$deadline = (Get-Date).AddSeconds(45); do { try { $r = Invoke-WebRequest '%API_ORIGIN%/ready' -UseBasicParsing -TimeoutSec 2; if ($r.StatusCode -eq 200) { exit 0 } } catch {}; Start-Sleep -Milliseconds 500 } while ((Get-Date) -lt $deadline); exit 1"
if errorlevel 1 goto backend_not_ready

:backend_running
echo Backend is ready. Student registration admin panel: %API_ORIGIN%/admin/

where livekit-server >nul 2>nul
if errorlevel 1 goto no_livekit
echo Starting LiveKit in development mode at ws://localhost:7880 ...
start "University Messenger LiveKit" livekit-server --dev --bind 127.0.0.1
goto frontend

:no_livekit
echo LiveKit server was not found on PATH. Messaging works, but calls need LiveKit on port 7880.

:frontend
echo Starting Flutter frontend in Chrome at %WEB_ORIGIN% ...
rem START cannot launch a program whose path contains "(" or ")" - it returns 0
rem and silently starts nothing, which is why the frontend never appeared from
rem this folder. So START gets cmd.exe (no parentheses) and CALL resolves the
rem quoted, parenthesised flutter.bat path. cmd /k keeps the window open so
rem Flutter build errors stay readable, and still forwards hot-reload keys to
rem flutter run.
rem --web-hostname 127.0.0.1 makes the dev server bind (and Chrome open) the
rem IPv4 address instead of the unresolved "localhost" name.
start "University Messenger Frontend" /D "%FRONTEND%" cmd /k call "%FRONTEND%\flutter.bat" run --no-pub -d chrome --web-hostname 127.0.0.1 --web-port %TELEPAYAM_WEB_PORT% --dart-define=API_BASE_URL=%API_ORIGIN%/api/v1

echo Waiting for %WEB_ORIGIN% (the first web build can take a couple of minutes) ...
powershell -NoProfile -NonInteractive -Command "$deadline = (Get-Date).AddSeconds(300); do { try { $r = Invoke-WebRequest '%WEB_ORIGIN%' -UseBasicParsing -TimeoutSec 2; if ($r.StatusCode -eq 200) { exit 0 } } catch {}; Start-Sleep -Milliseconds 1000 } while ((Get-Date) -lt $deadline); exit 1"
if errorlevel 1 goto frontend_not_ready

echo Frontend is serving at %WEB_ORIGIN%
echo Backend and frontend are running in separate windows. Close them to stop.
endlocal
exit /b 0

:frontend_not_ready
echo The frontend did not come up at %WEB_ORIGIN%. Check the Flutter window for errors.
exit /b 1

:flutter_failed
popd
echo Flutter dependencies could not be resolved. Check the error above and use Flutter 3.47 or newer.
exit /b 1

:python_missing
echo Python was not found. Create backend\.venv or add Python to PATH.
exit /b 1

:deps_missing
echo Backend dependencies are missing for %PYTHON%.
echo Install them with: "%PYTHON%" -m pip install -e "%BACKEND%"
exit /b 1

:migration_failed
popd
echo Backend migration failed.
exit /b 1

:api_outdated
echo Port %TELEPAYAM_API_PORT% is serving an outdated backend or another service.
echo Stop it, or run again with a free port, for example: set TELEPAYAM_API_PORT=8002
exit /b 1

:backend_not_ready
echo The backend did not become ready in time. Check the backend window for errors.
exit /b 1
