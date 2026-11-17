@echo off
setlocal
cd /d "%~dp0"
set "GODOT_EXE="
for /f "usebackq delims=" %%G in (`powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\find_godot.ps1"`) do if not defined GODOT_EXE set "GODOT_EXE=%%G"
if not defined GODOT_EXE (
  echo.
  echo [RUBEZH] Godot.exe ne naiden.
  echo Polozhi skachannyi Godot*.exe ryadom s etim BAT i zapusti snova.
  echo.
  pause
  exit /b 1
)
echo [RUBEZH] Godot: %GODOT_EXE%
"%GODOT_EXE%" --path "%~dp0"
if errorlevel 1 (
  echo.
  echo [RUBEZH] Godot zavershilsya s oshibkoi. Zapusti CHECK_RUBEZH.bat.
  pause
)
endlocal
