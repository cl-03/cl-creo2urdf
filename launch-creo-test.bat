@echo off
REM Launch Creo with cl-creo2urdf plugin for testing
REM

setlocal

REM Set Creo installation path
set CREO_PATH="D:\Program Files\PTC\Creo 12.4.0.0\Parametric\bin\parametric.exe"

REM Check if Creo exists
if not exist %CREO_PATH% (
    echo ERROR: Creo not found at %CREO_PATH%
    exit /b 1
)

REM Set Creo environment
set CREO_PARAMETRIC=D:\Program Files\PTC\Creo 12.4.0.0\Parametric
set CREO_COMMON_FILES=D:\Program Files\PTC\Creo 12.4.0.0\Common Files
set PATH=%CREO_PARAMETRIC%\bin;%CREO_COMMON_FILES%\bin;%PATH%

REM Set working directory to examples
cd /d "D:\Claude\cl-creo2urdf\examples\2bars"

echo ========================================
echo Launching Creo 12.4 with cl-creo2urdf
echo ========================================
echo.
echo Creo Path: %CREO_PATH%
echo Working Directory: %CD%
echo.
echo After Creo starts:
echo 1. Load the 2bars assembly
echo 2. The cl-creo2urdf plugin should be loaded automatically
echo 3. Check the Creo ribbon for the cl-creo2urdf tab
echo.

REM Launch Creo
start "" %CREO_PATH%

echo Creo launched. Check the application window.

endlocal
