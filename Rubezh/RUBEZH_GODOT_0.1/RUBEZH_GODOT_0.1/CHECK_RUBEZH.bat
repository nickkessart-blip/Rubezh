@echo off
setlocal
cd /d "%~dp0"
echo =====================================
echo       RUBEZH GODOT CHECK 0.1
echo =====================================
set ERR=0
for %%F in (
  "project.godot"
  "scenes\main.tscn"
  "scenes\player.tscn"
  "scripts\world_loader.gd"
  "scripts\player.gd"
  "scripts\hud.gd"
  "data\location.json"
  "data\survival.json"
) do (
  if exist %%F (
    echo [OK] %%~F
  ) else (
    echo [MISSING] %%~F
    set ERR=1
  )
)
if "%ERR%"=="1" (
  echo.
  echo [FAIL] V papke net odin ili neskolko failov.
  pause
  exit /b 1
)
set "GODOT_EXE="
for /f "usebackq delims=" %%G in (`powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\find_godot.ps1"`) do if not defined GODOT_EXE set "GODOT_EXE=%%G"
if not defined GODOT_EXE (
  echo.
  echo [WARN] Godot ne naiden. Struktura failov ispravna, no headless-proverka propushchena.
  pause
  exit /b 0
)
echo.
echo [CHECK] Zapusk Godot headless...
"%GODOT_EXE%" --headless --editor --path "%~dp0" --quit
if errorlevel 1 (
  echo.
  echo [FAIL] Godot nashol oshibku pri importe/proverke proekta.
  pause
  exit /b 2
)
echo.
echo [OK] Godot prochital proekt bez fatalnoi oshibki.
pause
endlocal
