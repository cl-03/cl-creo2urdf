# cl-creo2urdf

Pure Common Lisp implementation of a Creo Parametric to URDF exporter plugin, with C++ bridge layer for Creo Toolkit integration.

## Documentation

- **[QUICKSTART.md](QUICKSTART.md)** - Quick start guide
- **[DEVELOPERS.md](DEVELOPERS.md)** - Developer guide
- **[CHANGELOG.md](CHANGELOG.md)** - Release history
- **[RELEASE.md](RELEASE.md)** - Release checklist

## Overview

This library exports robot mechanisms from Creo Parametric assemblies to URDF format. It consists of:

1. **C++ Bridge Layer** - Wraps Creo Toolkit C++ API with a clean C interface
2. **Common Lisp Library** - Pure Lisp code that calls the bridge via CFFI
3. **Windows Installer** - C# application for one-click installation

## Requirements

### For Building

- **Windows 10/11** (64-bit)
- **Creo Parametric 9.0+** (with Toolkit SDK)
- **CMake 3.15+**
- **Visual Studio 2019/2022** (with C++ Desktop development workload)
- **.NET 8 SDK** (for installer, optional)
- **Common Lisp** (SBCL 2.1+, CCL 1.12+, or Allegro CL 10+)

### For Runtime

- **Creo Parametric 9.0+** (with valid Toolkit license)
- **cl-creo2urdf.dll** (included in releases)
- **Quicklisp** (for Lisp dependencies)

## Quick Start

### Option 1: Use Pre-built Installer (Recommended)

1. Download the latest release from [Releases](https://github.com/cl-03/cl-creo2urdf/releases)
2. Run `Creo2UrdfInstaller.exe` as Administrator
3. The installer will:
   - Detect your Creo installation
   - Copy plugin files
   - Configure `protk.dat`
   - Create desktop shortcut

### Option 2: Build from Source

```batch
# Clone repository
git clone https://github.com/cl-03/cl-creo2urdf.git
cd cl-creo2urdf

# Run install script (detects Creo automatically)
install.bat
```

### Option 3: Manual Build

```batch
# Configure with CMake
mkdir build && cd build
cmake ..\bridge -G "Visual Studio 17 2022" -A x64 ^
    -DCREO_TOOLKIT_PATH="C:\Program Files\PTC\Creo 11.0.3.0\Common Files"

# Build
cmake --build . --config Release

# Install (copy files manually)
copy bin\Release\creo_bridge.dll "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\bin\"
```

## Usage

### From Creo UI

1. **Start Creo Parametric**
2. **Load your assembly** (must use Pin/Slider/Ball/Fixed constraints)
3. **Click the "cl-creo2urdf" tab** in the ribbon
4. **Click "Export URDF"**
5. **Select configuration files**:
   - `config.yaml` - Export parameters
   - `joints.csv` - Joint limits and dynamics
6. **Select output directory**

### From Common Lisp

```lisp
;; Load the system
(asdf:load-system :cl-creo2urdf)

;; Export URDF
(cl-creo2urdf:run-creo2urdf
  :yaml-file "path/to/config.yaml"
  :csv-file "path/to/joints.csv"
  :output-path "path/to/output/")
```

### From Command Line (Batch Mode)

```batch
REM Set environment
set CREO_INSTALL_PATH=C:\Program Files\PTC\Creo 11.0.3.0\Common Files

REM Run Lisp script (using SBCL)
sbcl --load "export-script.lisp" ^
     --eval "(cl-creo2urdf:run-creo2urdf :yaml-file \"config.yaml\" :csv-file \"joints.csv\" :output-path \"output/\")" ^
     --quit
```

## Configuration

Example configuration files are provided in the `config/` directory:

- `example-config.yaml` - Complete example with all options documented
- `example-joints.csv` - CSV template for joint parameters
- `2bars.yaml` and `2bars.csv` - Simple two-link robot example

### YAML File (config.yaml)

```yaml
# Robot name in URDF
robotName: "my_robot"

# Rename elements (Creo name -> URDF name)
rename:
  BAR--BAR_LONGER: joint1
  BASE_LINK: base_link

# Root link and origin
root: "base_link"
originXYZ: [0.0, 0.0, 0.0]
originRPY: [0.0, 0.0, 0.0]

# Mesh export settings
exportMeshes: true
meshFormat: "stl_binary"
meshQuality: 5
scale: [0.001, 0.001, 0.001]  # mm to m

# Assigned masses (kg)
assignedMasses:
  link1: 1.5
  link2: 2.0

# Assigned inertias (kg*m^2)
assignedInertias:
  - linkName: link1
    xx: 0.001
    yy: 0.002
    zz: 0.001

# Exported frames
exportedFrames:
  - frameName: SCSYS_TOOL
    frameReferenceLink: tool_link
    exportedFrameName: tool_frame

# Sensors
sensors:
  - linkName: base_link
    frameName: SCSYS_IMU
    sensorType: imu
    updateRate: 100.0
```

### CSV File (joints.csv)

```csv
joint_name,lower_limit,upper_limit,velocity_limit,effort_limit,damping,friction
joint1,-180,180,10.0,100.0,0.1,0.05
joint2,-90,90,5.0,50.0,0.05,0.02
```

**Note:** Position limits are specified in **degrees** for revolute joints and **meters** for prismatic joints.

## Assembly Requirements

For successful URDF export, your Creo assembly must:

1. **Use mechanism constraints** (not assembly constraints):
   - **Pin** → Revolute joint
   - **Slider** → Prismatic joint
   - **Ball** → Spherical joint (exported as 3 revolute joints)
   - **Fixed/Weld** → Fixed joint

2. **Define coordinate systems** on each part:
   - Default: First CSYS found
   - Custom: Specify in `linkFrames` section of YAML

3. **Have valid mass properties**:
   - Assigned in YAML, or
   - Calculated from Creo model

## Architecture

```
cl-creo2urdf/
├── bridge/                 # C++ Bridge layer
│   ├── include/creo_bridge.h   # C API header
│   ├── src/creo_bridge.cpp     # C API implementation
│   └── CMakeLists.txt          # CMake build config
├── src/                    # Common Lisp source
│   ├── utils.lisp          # Utilities, constants, errors
│   ├── transform.lisp      # 4x4 transform operations
│   ├── creo-ffi.lisp       # CFFI bindings
│   ├── element-tree.lisp   # Joint extraction from Creo
│   ├── joint.lisp          # URDF joint generation
│   ├── link.lisp           # Link and inertia handling
│   ├── config.lisp         # YAML/CSV parsing
│   ├── urdf-generator.lisp # URDF XML generation
│   ├── sensors.lisp        # Sensor configuration
│   ├── mesh-export.lisp    # Mesh export (STL/STEP)
│   └── main.lisp           # Entry points
├── installer/              # Windows installer (C#/.NET 8)
│   └── Creo2UrdfInstaller/
│       ├── Program.cs
│       ├── Creo2UrdfInstaller.csproj
│       └── app.manifest
├── config/                 # Creo plugin configuration
│   ├── protk.dat           # Plugin registration
│   ├── protk.dat.in        # Template
│   ├── ribbon/cl-creo2urdf.rbn  # Ribbon UI
│   ├── text/usascii/       # Message files
│   ├── example-config.yaml # Example YAML config
│   ├── example-joints.csv  # Example joint params
│   ├── 2bars.yaml          # Simple robot example
│   └── 2bars.csv
├── examples/               # Example scripts
│   ├── export-script.lisp
│   └── run-export.bat
├── tests/                  # FiveAM test suite
│   ├── package.lisp
│   └── tests.lisp
├── install.bat             # Quick install script
├── cl-creo2urdf.asd        # ASDF system definition
├── package.lisp            # Package definition
└── README.md               # This file
```

## Building the Lisp Library

```lisp
;; Using Quicklisp
(pushnew #P"/path/to/cl-creo2urdf/" asdf:*central-registry*)
(ql:quickload :cl-creo2urdf)

;; Or manually
(asdf:load-system :cl-creo2urdf)
```

## Testing

```lisp
;; Run test suite
(asdf:test-system :cl-creo2urdf)

;; Or directly
(cl-creo2urdf/tests:run-all-tests)
```

## Troubleshooting

### "Failed to load Creo Bridge"

1. Ensure `creo_bridge.dll` is in the PATH or same directory as Lisp
2. Check that Creo is installed and `CREO_INSTALL_PATH` is set
3. Verify Visual Studio C++ redistributables are installed

### "No active Creo model"

1. The plugin requires Creo to be running
2. Load an assembly before clicking Export
3. For batch mode, use the command-line interface

### "Joint type not supported"

Only these constraint types are supported:
- Pin (Revolute)
- Slider (Prismatic)
- Ball (Spherical → 3x Revolute)
- Fixed/Weld (Fixed)

### Mesh export fails

1. Check that the part has a valid CSYS
2. Verify write permissions in output directory
3. Try ASCII format instead of binary

## License

BSD-3-Clause License - see [LICENSE](LICENSE) file for details.

## References

- [Creo Toolkit Documentation](https://support.ptc.com/help/creo_toolkit/)
- [URDF Specification](http://wiki.ros.org/urdf/XML)
- [iDynTree](https://github.com/robotology/idyntree)
- Original C++ project: [mesh-iit/creo2urdf](https://github.com/mesh-iit/creo2urdf)

## Related Projects

- [cl-creo2urdf](https://github.com/cl-creo2urdf/cl-creo2urdf) - This project
- [URDF.jl](https://github.com/JuliaRobotics/URDF.jl) - Julia URDF parser
- [robotics-toolbox-python](https://github.com/petercorke/robotics-toolbox-python) - Python robotics toolbox

## Getting Help

- **Documentation**: See files in this directory
- **Issues**: Report at https://github.com/cl-creo2urdf/issues
- **Discussions**: https://github.com/cl-creo2urdf/discussions
