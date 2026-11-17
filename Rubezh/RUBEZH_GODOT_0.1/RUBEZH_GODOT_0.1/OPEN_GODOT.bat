@echo off
setlocal
cd /d "%~dp0"
set "GODOT_EXE="
for /f "usebackq delims=" %%G in (`powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\find_godot.ps1"`) do if not defined GODOT_EXE set "GODOT_EXE=%%G"
if not defined GODOT_EXE (
  echo [RUBEZH] Godot.exe ne naiden. Polozhi Godot*.exe ryadom s BAT.
  pause
  exit /b 1
)
"%GODOT_EXE%" --editor --path "%~dp0"
endlocal
