@echo off
setlocal
cd /d "%~dp0"

set "PROJECT_DIR=%~dp0"
if "%PROJECT_DIR:~-1%"=="\" set "PROJECT_DIR=%PROJECT_DIR:~0,-1%"

set "GODOT_EXE="

for %%F in ("%PROJECT_DIR%\Godot*.exe") do (
    if exist "%%~fF" (
        set "GODOT_EXE=%%~fF"
        goto :found
    )
)

echo [RUBEZH] ERROR: Godot ne nayden ryadom s etim BAT.
echo Polozhi Godot_v4.7.2-stable_win64.exe v papku:
echo "%PROJECT_DIR%"
pause
exit /b 1

:found
echo [RUBEZH] Godot: "%GODOT_EXE%"
echo [RUBEZH] Project: "%PROJECT_DIR%"
"%GODOT_EXE%" --path "%PROJECT_DIR%"
set "ERR=%ERRORLEVEL%"

if not "%ERR%"=="0" (
    echo.
    echo [RUBEZH] Godot zavershilsya s kodom %ERR%.
    pause
)

endlocal
exit /b %ERR%
