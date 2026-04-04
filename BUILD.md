# Build Instructions for cl-creo2urdf

This document provides detailed build instructions for developers.

## Prerequisites

Before building, ensure you have:

1. **Creo Parametric 9.0+** with Toolkit SDK
2. **Visual Studio 2019/2022** with C++ Desktop workload
3. **CMake 3.15+**
4. **.NET 8 SDK** (optional, for installer)
5. **Common Lisp** (SBCL recommended)

## Environment Setup

### Set Creo Installation Path

```batch
REM Set environment variable (permanent)
setx CREO_INSTALL_PATH "C:\Program Files\PTC\Creo 11.0.3.0\Common Files"

REM Or for current session only
set CREO_INSTALL_PATH=C:\Program Files\PTC\Creo 11.0.3.0\Common Files
```

### Verify Creo Installation

```batch
REM Check if Creo Toolkit headers exist
dir "%CREO_INSTALL_PATH%\includes\ProToolkit"

REM Check if Creo Toolkit libraries exist
dir "%CREO_INSTALL_PATH%\x86e_win64\obj\protoolkit.lib"
```

## Building with CMake

### Step 1: Create Build Directory

```batch
cd D:\Claude\cl-creo2urdf
mkdir build
cd build
```

### Step 2: Configure with CMake

```batch
cmake ..\bridge ^
    -G "Visual Studio 17 2022" ^
    -A x64 ^
    -DCREO_TOOLKIT_PATH="%CREO_INSTALL_PATH%" ^
    -DCMAKE_BUILD_TYPE=Release
```

### Step 3: Build

```batch
REM Build Release configuration
cmake --build . --config Release

REM Or build Debug configuration
cmake --build . --config Debug
```

### Step 4: Install (Optional)

```batch
REM Install to default location
cmake --install . --prefix "C:\Program Files\cl-creo2urdf"

REM Or install to Creo plugin directory
cmake --install . --prefix "%CREO_INSTALL_PATH%\..\cl-creo2urdf"
```

## Building with Visual Studio

### Step 1: Open Solution

Double-click `cl-creo2urdf.sln` to open in Visual Studio.

### Step 2: Configure Properties

1. Right-click project → Properties
2. Navigate to **C/C++** → **General**
3. Verify **Additional Include Directories** points to Creo includes:
   - `$(CREO_INSTALL_PATH)\includes`
   - `$(CREO_INSTALL_PATH)\includes\ProToolkit`
4. Navigate to **Linker** → **Input**
5. Verify **Additional Library Directories** points to Creo libs:
   - `$(CREO_INSTALL_PATH)\x86e_win64\obj`
   - `$(CREO_INSTALL_PATH)\MCode\x86e_win64\obj`

### Step 3: Build

- Press **Ctrl+Shift+B** or
- Select **Build** → **Build Solution**

## Building the Installer

### Prerequisites

- .NET 8 SDK installed
- Bridge library built successfully

### Build Commands

```batch
cd installer\Creo2UrdfInstaller

dotnet publish -c Release ^
    -r win-x64 ^
    --self-contained true ^
    -o "..\..\build\installer"
```

### Output

The installer executable will be at:
- `build\installer\Creo2UrdfInstaller.exe`

## Building Lisp Documentation

### Using Quicklisp

```lisp
;; Load Quicklisp
(load "quicklisp/setup.lisp")
(ql:quickload :cffi)
(ql:quickload :trivial-features)

;; Load cl-creo2urdf
(pushnew #P"D:/Claude/cl-creo2urdf/" asdf:*central-registry*)
(asdf:load-system :cl-creo2urdf)

;; Generate documentation (if using docstrings)
;; (asdf:load-system :cl-creo2urdf-docs)
```

## Running Tests

### C++ Tests

```batch
cd build
ctest --output-on-failure
```

### Lisp Tests

```lisp
(asdf:test-system :cl-creo2urdf)

;; Or directly
(fiveam:run! :cl-creo2urdf/tests)
```

## Common Build Issues

### Issue 1: "Creo Toolkit not found"

**Solution:**
```batch
REM Verify CREO_INSTALL_PATH is set correctly
echo %CREO_INSTALL_PATH%

REM Check if directories exist
dir "%CREO_INSTALL_PATH%\includes"
dir "%CREO_INSTALL_PATH%\x86e_win64\obj"
```

### Issue 2: "MSVCRT.dll not found"

**Solution:**
- Install Visual Studio C++ Redistributable
- Or copy required DLLs to output directory

### Issue 3: "Access denied" during install

**Solution:**
- Run as Administrator
- Or install to a user-writable directory

### Issue 4: "LINK : fatal error LNK1181: cannot open input file 'protoolkit.lib'"

**Solution:**
- Verify Creo Toolkit libraries exist
- Check library path in CMakeLists.txt or project settings
- Ensure matching architecture (x64 vs x86)

## Build Output

After successful build, you should have:

```
build/
├── bin/
│   ├── Release/
│   │   └── creo_bridge.dll      # Main bridge library
│   └── Debug/
│       └── creo_bridge.dll
├── lib/
│   └── creo_bridge.lib           # Import library
└── installer/
    └── Creo2UrdfInstaller.exe    # Windows installer
```

## Clean Build

To perform a clean build:

```batch
REM Remove build directory
rmdir /s /q build

REM Recreate and rebuild
mkdir build
cd build
cmake ..\bridge -G "Visual Studio 17 2022" -A x64
cmake --build . --config Release
```

## Build Configuration Options

### CMake Options

| Option | Default | Description |
|--------|---------|-------------|
| `CREO_TOOLKIT_PATH` | (env var) | Path to Creo installation |
| `BUILD_SHARED_LIBS` | ON | Build shared library |
| `CMAKE_BUILD_TYPE` | Release | Build type (Debug/Release) |

### Example with Custom Options

```batch
cmake ..\bridge ^
    -G "Visual Studio 17 2022" ^
    -A x64 ^
    -DCREO_TOOLKIT_PATH="C:\Program Files\PTC\Creo 11.0.3.0\Common Files" ^
    -DBUILD_SHARED_LIBS=ON ^
    -DCMAKE_BUILD_TYPE=Debug
```

## Troubleshooting

### Enable Verbose CMake Output

```batch
cmake ..\bridge -DCMAKE_VERBOSE_MAKEFILE=ON
```

### Check CMake Configuration

```batch
cmake ..\bridge --debug-output
cmake ..\bridge --trace
```

### Inspect Build Files

After configuration, check:
- `build/CMakeCache.txt` - CMake configuration cache
- `build/CMakeFiles/CMakeOutput.log` - Build output log

---
Last updated: 2024-04-04
