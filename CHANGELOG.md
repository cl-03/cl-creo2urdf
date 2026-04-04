# Changelog

All notable changes to this project will be documented in this file.

## [0.1.0] - 2024-04-04

### Added

- **Core Lisp Implementation**
  - `package.lisp` - Package definition
  - `src/utils.lisp` - Constants, log levels, error conditions, math utilities
  - `src/transform.lisp` - 4x4 homogeneous transform operations
  - `src/creo-ffi.lisp` - CFFI bindings to C++ bridge layer
  - `src/element-tree.lisp` - ElementTree parsing for joint extraction
  - `src/joint.lisp` - URDF joint structures and validation
  - `src/link.lisp` - Link structures and spatial inertia
  - `src/config.lisp` - YAML/CSV configuration parsing
  - `src/urdf-generator.lisp` - URDF XML generation
  - `src/sensors.lisp` - Sensor handling (IMU, camera, FT sensors)
  - `src/mesh-export.lisp` - Mesh export (STL binary/ascii, STEP)
  - `src/main.lisp` - Main entry points

- **C++ Bridge Layer**
  - `bridge/include/creo_bridge.h` - C API header (60+ functions)
  - `bridge/src/creo_bridge.cpp` - Full Creo Toolkit wrapper implementation
  - `bridge/CMakeLists.txt` - CMake build configuration

- **Creo Integration**
  - `config/protk.dat` - Creo plugin registration
  - `config/ribbon/cl-creo2urdf.rbn` - Ribbon UI definition
  - `config/text/usascii/creo2urdf.txt` - Message definitions
  - `config/text/usascii/ui.dat` - UI strings

- **Windows Installer**
  - `installer/Creo2UrdfInstaller/Program.cs` - C# GUI installer
  - `installer/Creo2UrdfInstaller/Creo2UrdfInstaller.csproj` - .NET 8 project
  - `installer/Creo2UrdfInstaller/app.manifest` - Admin privileges manifest
  - `install.bat` - Quick build and install script

- **Configuration Examples**
  - `config/example-config.yaml` - Complete configuration reference
  - `config/example-joints.csv` - Joint parameters template
  - `config/2bars.yaml` - Simple two-link robot example
  - `config/2bars.csv` - Two-link joint parameters

- **Tests**
  - `tests/package.lisp` - Test package definition
  - `tests/tests.lisp` - 15+ FiveAM tests

- **Documentation**
  - `README.md` - Complete usage documentation
  - `LICENSE` - BSD 3-Clause License
  - `.gitignore` - Git ignore rules

### Architecture

```
cl-creo2urdf/
├── bridge/                 # C++ Bridge layer (Creo Toolkit wrapper)
│   ├── include/creo_bridge.h
│   ├── src/creo_bridge.cpp
│   └── CMakeLists.txt
├── src/                    # Common Lisp implementation
│   ├── utils.lisp
│   ├── transform.lisp
│   ├── creo-ffi.lisp
│   ├── element-tree.lisp
│   ├── joint.lisp
│   ├── link.lisp
│   ├── config.lisp
│   ├── urdf-generator.lisp
│   ├── sensors.lisp
│   ├── mesh-export.lisp
│   └── main.lisp
├── installer/              # Windows installer (C#/.NET 8)
│   └── Creo2UrdfInstaller/
├── config/                 # Creo plugin configuration
│   ├── protk.dat
│   ├── text/usascii/
│   └── ribbon/
├── tests/                  # FiveAM test suite
├── install.bat             # Quick install script
└── README.md
```

### Usage

```lisp
;; Load the system
(asdf:load-system :cl-creo2urdf)

;; Export from Creo UI
(run-creo2urdf :yaml-file "config.yaml"
               :csv-file "joints.csv"
               :output-path "output/")
```

### Requirements

- **Creo Parametric 9.0+** with Toolkit SDK
- **CMake 3.15+**
- **Visual Studio 2019/2022** (C++ Desktop workload)
- **Common Lisp** (SBCL 2.1+, CCL 1.12+, or Allegro CL 10+)
- **CFFI** and **trivial-features** (Quicklisp)
