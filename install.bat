@echo off
REM cl-creo2urdf Quick Install Script
REM This script builds and installs the cl-creo2urdf plugin for Creo

setlocal EnableDelayedExpansion

echo ========================================
echo cl-creo2urdf Installer
echo ========================================
echo.

REM Check for Creo installation
set CREO_PATH=
for %%P in (
    "C:\Program Files\PTC\Creo 11.0.3.0\Common Files"
    "C:\Program Files\PTC\Creo 11.0.2.0\Common Files"
    "C:\Program Files\PTC\Creo 11.0.1.0\Common Files"
    "C:\Program Files\PTC\Creo 11.0.0.0\Common Files"
    "C:\Program Files\PTC\Creo 10.0.0.0\Common Files"
    "C:\Program Files\PTC\Creo 9.0.8.0\Common Files"
    "C:\Program Files\PTC\Creo 9.0.7.0\Common Files"
) do (
    if exist %%P (
        set CREO_PATH=%%P
        goto :found_creo
    )
)

:found_creo
if "%CREO_PATH%"=="" (
    echo ERROR: Creo installation not found!
    echo Please install Creo 9.0+ or set CREO_INSTALL_PATH environment variable.
    pause
    exit /b 1
)

echo Found Creo at: %CREO_PATH%
echo.

REM Check for CMake
where cmake >nul 2>nul
if %ERRORLEVEL% neq 0 (
    echo ERROR: CMake not found!
    echo Please install CMake 3.15+ from https://cmake.org/download/
    pause
    exit /b 1
)

REM Check for Visual Studio Build Tools
set VS_BUILD_TOOLS=0
if exist "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools" set VS_BUILD_TOOLS=1
if exist "C:\Program Files (x86)\Microsoft Visual Studio\2019\BuildTools" set VS_BUILD_TOOLS=1

if %VS_BUILD_TOOLS%==0 (
    echo ERROR: Visual Studio Build Tools not found!
    echo Please install from: https://aka.ms/vs/17/release/vs_buildtools.exe
    echo Select "Desktop development with C++" workload.
    pause
    exit /b 1
)

REM Check for .NET 8 SDK (for installer)
where dotnet >nul 2>nul
if %ERRORLEVEL% neq 0 (
    echo WARNING: .NET SDK not found. Installer will not be built.
    echo Download from: https://dotnet.microsoft.com/download/dotnet/8.0
    echo.
    set BUILD_INSTALLER=0
) else (
    set BUILD_INSTALLER=1
)

echo.
echo Building Creo Bridge library...
echo.

REM Create build directory
if not exist "build" mkdir build
cd build

REM Run CMake
cmake ..\bridge ^
    -G "Visual Studio 17 2022" ^
    -A x64 ^
    -DCREO_TOOLKIT_PATH="%CREO_PATH%" ^
    -DCMAKE_BUILD_TYPE=Release

if %ERRORLEVEL% neq 0 (
    echo ERROR: CMake configuration failed!
    cd ..
    pause
    exit /b 1
)

REM Build
cmake --build . --config Release

if %ERRORLEVEL% neq 0 (
    echo ERROR: Build failed!
    cd ..
    pause
    exit /b 1
)

echo.
echo Build successful!
echo.

REM Install
set PLUGIN_DIR=%CREO_PATH%\..\cl-creo2urdf

echo Installing to: %PLUGIN_DIR%
echo.

if not exist "%PLUGIN_DIR%" mkdir "%PLUGIN_DIR%"
if not exist "%PLUGIN_DIR%\bin" mkdir "%PLUGIN_DIR%\bin"
if not exist "%PLUGIN_DIR%\text\usascii" mkdir "%PLUGIN_DIR%\text\usascii"
if not exist "%PLUGIN_DIR%\ribbon" mkdir "%PLUGIN_DIR%\ribbon"

REM Copy files
copy /Y "bin\Release\creo_bridge.dll" "%PLUGIN_DIR%\bin\"
copy /Y "..\config\text\usascii\*.txt" "%PLUGIN_DIR%\text\usascii\"
copy /Y "..\config\ribbon\*.rbn" "%PLUGIN_DIR%\ribbon\"

REM Create protk.dat
echo name cl-creo2urdf > "%CREO_PATH%\..\protk.dat"
echo Startup DLL >> "%CREO_PATH%\..\protk.dat"
echo Allow_stop TRUE >> "%CREO_PATH%\..\protk.dat"
echo Delay_start FALSE >> "%CREO_PATH%\..\protk.dat"
echo exec_file %PLUGIN_DIR%\bin\creo_bridge.dll >> "%CREO_PATH%\..\protk.dat"
echo text_dir %PLUGIN_DIR%\text >> "%CREO_PATH%\..\protk.dat"
echo message_dir %PLUGIN_DIR%\text >> "%CREO_PATH%\..\protk.dat"
echo END >> "%CREO_PATH%\..\protk.dat"

echo.
echo Installation completed!
echo.
echo Next steps:
echo 1. Start Creo Parametric
echo 2. Look for the "cl-creo2urdf" tab in the ribbon
echo 3. Click "Export URDF" to export your assembly
echo.
echo For Lisp usage:
echo   (asdf:load-system :cl-creo2urdf)
echo   (cl-creo2urdf:run-creo2urdf :yaml-file "config.yaml" :csv-file "joints.csv" :output-path "output/")
echo.

if %BUILD_INSTALLER%==1 (
    echo Building Windows installer...
    cd ..\installer\Creo2UrdfInstaller
    dotnet publish -c Release -r win-x64 --self-contained true -o "..\..\build\installer"
    if %ERRORLEVEL% equ 0 (
        echo.
        echo Installer created at: build\installer\Creo2UrdfInstaller.exe
    )
    cd ..\..
)

cd ..
pause
