# Building cl-creo2urdf C++ Bridge

## Prerequisites

- **Windows 10/11 x64**
- **Visual Studio 2022** (Community, Professional, or Enterprise)
  - C++ Desktop Development workload
- **Creo Parametric 12.4.0.0** (or compatible version)
- **CMake 3.15+**

## Build Instructions

### Option 1: Using build.bat (Recommended)

```batch
cd D:\Claude\cl-creo2urdf\bridge
build.bat
```

The resulting DLL will be at: `build/bin/Release/creo_bridge.dll`

### Option 2: Manual CMake

```batch
cd D:\Claude\cl-creo2urdf\bridge
mkdir build && cd build

REM Configure
cmake .. -G "Visual Studio 17 2022" -A x64 ^
    -DCREO_TOOLKIT_PATH="D:/Program Files/PTC/Creo 12.4.0.0/Common Files"

REM Build
cmake --build . --config Release
```

### Option 3: Visual Studio IDE

1. Open `build/CMakeLists.txt` in Visual Studio
2. Select "Release" configuration
3. Build the `creo_bridge` target

## Output Files

After successful build:
- `build/bin/Release/creo_bridge.dll` - Main bridge DLL
- `build/lib/Release/creo_bridge.lib` - Import library

## Installation

### Copy DLL to Creo Plugin Directory

```batch
copy build\bin\Release\creo_bridge.dll D:\Claude\cl-creo2urdf\
```

### Update protk.dat

Edit `D:\Program Files\PTC\Creo 12.4.0.0\Common Files\protk.dat`:

```
name cl-creo2urdf
Startup DLL
Allow_stop TRUE
Delay_start FALSE
exec_file D:\Claude\cl-creo2urdf\creo_bridge.dll
text_dir .\cl-creo2urdf\text
message_dir .\cl-creo2urdf\text
END
```

### Register the DLL (if required)

Some Creo installations require DLL registration:

```batch
REM Run as Administrator
regsvr32 D:\Claude\cl-creo2urdf\creo_bridge.dll
```

## Troubleshooting

### "Visual Studio not found"
Ensure VS 2022 is installed with C++ workload. Run `vswhere.exe` to verify.

### "Creo Toolkit not found"
Verify Creo 12.4.0.0 is installed and `CREO_TOOLKIT_PATH` points to Common Files.

### "ProToolkit.h not found"
The include paths in CMakeLists.txt should be correct. Check that Creo installation is complete.

### "Link error: protoolkit.lib not found"
Verify `x86e_win64/obj` directory exists under Creo installation.

## Architecture Notes

The bridge DLL exports C-style functions that wrap the C++ Creo Toolkit API.
This allows Common Lisp (via CFFI) to call into Creo Toolkit without dealing
with C++ name mangling or ABI issues.

### Key Dependencies
- `ProToolkit.lib` - Creo Toolkit import library
- `ProToolkitDLL.lib` - Creo Toolkit DLL import library
- Windows SDK

## Version Compatibility

| Bridge Version | Creo Version |
|---------------|--------------|
| 1.0.0 | 12.4.0.0 |
| 1.0.0 | 11.x.x.x |
| 1.0.0 | 10.x.x.x |
