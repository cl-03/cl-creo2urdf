@echo off
REM Build script for cl-creo2urdf C++ Bridge
REM Requires: Visual Studio 2022, Creo 12.4.0.0

setlocal enabledelayedexpansion

echo ============================================
echo Building cl-creo2urdf C++ Bridge
echo ============================================

REM Set Creo Toolkit path
set CREO_TOOLKIT_PATH=D:\Program Files\PTC\Creo 12.4.0.0\Common Files

REM Verify Creo installation
if not exist "%CREO_TOOLKIT_PATH%" (
    echo ERROR: Creo Toolkit not found at %CREO_TOOLKIT_PATH%
    exit /b 1
)

echo Creo Toolkit Path: %CREO_TOOLKIT_PATH%

REM Setup Visual Studio environment (adjust path if needed)
set VS_PATH=C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat
if not exist "%VS_PATH%" (
    set VS_PATH=C:\Program Files\Microsoft Visual Studio\2022\Professional\VC\Auxiliary\Build\vcvars64.bat
)
if not exist "%VS_PATH%" (
    set VS_PATH=C:\Program Files\Microsoft Visual Studio\2022\Enterprise\VC\Auxiliary\Build\vcvars64.bat
)

if not exist "%VS_PATH%" (
    echo ERROR: Visual Studio 2022 not found
    exit /b 1
)

echo Visual Studio Path: %VS_PATH%

REM Initialize VS environment
call "%VS_PATH%"

REM Create build directory
set BUILD_DIR=%~dp0build
if not exist "%BUILD_DIR%" mkdir "%BUILD_DIR%"

cd /d "%BUILD_DIR%"

REM Configure with CMake
echo Configuring CMake...
cmake .. ^
    -G "Visual Studio 17 2022" ^
    -A x64 ^
    -DCREO_TOOLKIT_PATH="%CREO_TOOLKIT_PATH%" ^
    -DCMAKE_BUILD_TYPE=Release

if errorlevel 1 (
    echo ERROR: CMake configuration failed
    exit /b 1
)

REM Build
echo Building Release configuration...
cmake --build . --config Release -- /m

if errorlevel 1 (
    echo ERROR: Build failed
    exit /b 1
)

REM Copy DLL to output location
echo.
echo ============================================
echo Build completed successfully!
echo ============================================
echo Output: %BUILD_DIR%\bin\Release\creo_bridge.dll

endlocal
