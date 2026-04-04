@echo off
REM Launch Creo with cl-creo2urdf plugin - Fixed version
REM Adds required DLL paths to environment

setlocal

REM Set Creo installation paths
set CREO_ROOT=D:\Program Files\PTC\Creo 12.4.0.0
set CREO_PARAMETRIC=%CREO_ROOT%\Parametric
set CREO_COMMON=%CREO_ROOT%\Common Files

REM Add Creo library paths to PATH (required for creo2urdf.dll dependencies)
set PATH=%CREO_COMMON%\x86e_win64\obj;%CREO_COMMON%\x86e_win64\lib;%CREO_COMMON%\bin;%CREO_PARAMETRIC%\bin;%PATH%

REM Verify关键 DLL 是否存在
if not exist "%CREO_COMMON%\x86e_win64\obj\ucore68.dll" (
    echo WARNING: ucore68.dll not found in expected location
)

REM Set working directory
cd /d "%CREO_ROOT%"

echo ============================================
echo Launching Creo 12.4 with cl-creo2urdf
echo ============================================
echo Creo Root: %CREO_ROOT%
echo PATH updated with Creo library directories
echo.

REM Launch Creo
start "" "%CREO_PARAMETRIC%\bin\parametric.exe"

echo Creo launched. The cl-creo2urdf plugin should load automatically.
echo Check the Creo ribbon for the cl-creo2urdf tab.

endlocal
