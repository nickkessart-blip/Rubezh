@echo off
setlocal
cd /d "%~dp0"

set "PATCH_DIR=%~dp0patch"
set "PROJECT_DIR=%~dp0"

if not exist "%PROJECT_DIR%project.godot" (
    echo.
    echo [RUBEZH] Ne nayden project.godot.
    echo.
    echo Raspakuy soderzhimoe etogo ZIP PRYAMO v papku proekta,
    echo gde uzhe lezhat project.godot i Godot*.exe.
    echo Posle etogo zapusti APPLY_WORLD_FIX.bat eshche raz.
    echo.
    pause
    exit /b 1
)

if not exist "%PROJECT_DIR%scripts" mkdir "%PROJECT_DIR%scripts"

if exist "%PROJECT_DIR%scripts\world_loader.gd" (
    copy /y "%PROJECT_DIR%scripts\world_loader.gd" "%PROJECT_DIR%scripts\world_loader.gd.bak" >nul
)

copy /y "%PATCH_DIR%\scripts\world_loader.gd" "%PROJECT_DIR%scripts\world_loader.gd" >nul

if errorlevel 1 (
    echo [RUBEZH] OSHIBKA kopirovaniya.
    pause
    exit /b 1
)

echo.
echo [RUBEZH] FIX 0.1.2 ustanovlen.
echo Backup: scripts\world_loader.gd.bak
echo.
echo Teper zapusti RUBEZH_START_FIX_2.bat ili START_RUBEZH.bat.
echo.
pause
endlocal
