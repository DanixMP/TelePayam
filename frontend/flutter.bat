@echo off
setlocal EnableExtensions DisableDelayedExpansion

set "FLUTTER_SDK="
set "FLUTTER="
if exist "%~dp0.flutter-sdk-path" set /p "FLUTTER_SDK=" < "%~dp0.flutter-sdk-path"

if defined FLUTTER_SDK (
  set "FLUTTER=%FLUTTER_SDK%\bin\flutter.bat"
) else (
  for /f "delims=" %%F in ('where.exe flutter.bat 2^>nul') do (
    if /i not "%%~fF"=="%~f0" if not defined FLUTTER set "FLUTTER=%%~fF"
  )
)

if not defined FLUTTER (
  >&2 echo Install Flutter 3.47 or newer and add it to PATH or set frontend\.flutter-sdk-path.
  exit /b 1
)

for %%F in ("%FLUTTER%") do set "FLUTTER=%%~fF"
if /i "%FLUTTER%"=="%~f0" set "FLUTTER="
if not exist "%FLUTTER%" (
  >&2 echo frontend\.flutter-sdk-path must point to a Flutter SDK folder containing bin\flutter.bat.
  exit /b 1
)

for %%F in ("%FLUTTER%") do set "PATH=%%~dpF;%PATH%"
"%FLUTTER%" %*
