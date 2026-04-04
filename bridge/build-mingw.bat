@echo off
REM Build script for cl-creo2urdf C++ Bridge using MinGW-w64
REM Requires: MinGW-w64 with g++, Creo 12.4.0.0

setlocal enabledelayedexpansion

echo ============================================
echo Building cl-creo2urdf C++ Bridge (MinGW)
echo ============================================

REM Set Creo Toolkit paths
set CREO_BASE=D:\Program Files\PTC\Creo 12.4.0.0\Common Files
set CREO_INCLUDE1=%CREO_BASE%\otk\otk_cpp\include
set CREO_INCLUDE2=%CREO_BASE%\protoolkit\includes
set CREO_LIB_DIR=%CREO_BASE%\protoolkit\x86e_win64\obj

REM Verify Creo installation
if not exist "%CREO_INCLUDE1%\pfcGlobal.h" (
    echo ERROR: Creo headers not found at %CREO_INCLUDE1%
    exit /b 1
)

if not exist "%CREO_LIB_DIR%" (
    echo ERROR: Creo libs not found at %CREO_LIB_DIR%
    exit /b 1
)

echo Creo Include Path 1: %CREO_INCLUDE1%
echo Creo Include Path 2: %CREO_INCLUDE2%
echo Creo Lib Path: %CREO_LIB_DIR%

REM Check for g++
where g++ >nul 2>&1
if errorlevel 1 (
    echo ERROR: g++ not found in PATH
    exit /b 1
)

echo GCC Version:
g++ --version

REM Create build directory
set BUILD_DIR=%~dp0build-mingw
if not exist "%BUILD_DIR%" mkdir "%BUILD_DIR%"
cd /d "%BUILD_DIR%"

REM Compile
echo Building with g++...

g++ -shared -o creo_bridge.dll ^
    -I"%CREO_INCLUDE1%" ^
    -I"%CREO_INCLUDE2%" ^
    -I"%~dp0include" ^
    -L"%CREO_LIB_DIR%" ^
    "%~dp0src\creo_bridge.cpp" ^
    -D_CREO_BRIDGE_EXPORTS ^
    -DUNICODE -D_UNICODE ^
    -DPRO_TOOLKIT_MAX_VERSION=124 ^
    -static-libgcc -static-libstdc++ ^
    -Wl,--add-needed,protk_dllmd_NU.lib ^
    -Wl,--add-needed,otk_cpp_md.lib ^
    -lopengl32 -lglu32 ^
    -lole32 -loleaut32 ^
    -m64

if errorlevel 1 (
    echo.
    echo ============================================
    echo ERROR: Build failed
    echo ============================================
    echo Note: MinGW may not be compatible with Creo's MSVC-built libraries.
    echo Visual Studio 2022 is recommended for building the bridge.
    exit /b 1
)

REM Check if DLL was created
if not exist "creo_bridge.dll" (
    echo ERROR: creo_bridge.dll was not created
    exit /b 1
)

echo.
echo ============================================
echo Build completed successfully!
echo ============================================
echo Output: %BUILD_DIR%\creo_bridge.dll
echo.
echo To use the bridge:
echo 1. Copy creo_bridge.dll to D:\Claude\cl-creo2urdf\
echo 2. Update protk.dat to point to the new DLL
echo.

endlocal
