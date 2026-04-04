# Developer Guide

This document provides information for developers who want to understand or extend cl-creo2urdf.

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Creo Parametric UI                        │
│  ┌─────────────────────────────────────────────────────┐    │
│  │  Ribbon: "cl-creo2urdf" tab                         │    │
│  │  - Export URDF button                               │    │
│  │  - Settings button                                  │    │
│  └─────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                   Creo Toolkit (OTK)                         │
│  C++ API for accessing Creo internals                        │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│              C++ Bridge Layer (creo_bridge)                  │
│  - Wraps C++ OTK API with clean C interface                  │
│  - Handles ElementTree parsing                               │
│  - Extracts joint information                                │
│  - Exports meshes (STL, STEP)                                │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼ (CFFI)
┌─────────────────────────────────────────────────────────────┐
│              Common Lisp Library                              │
│  ├── creo-ffi.lisp    - CFFI bindings                        │
│  ├── element-tree.lisp - Joint extraction                    │
│  ├── joint.lisp       - URDF joint generation                │
│  ├── link.lisp        - Link and inertia handling            │
│  ├── config.lisp      - YAML/CSV parsing                     │
│  ├── urdf-generator.lisp - XML generation                    │
│  ├── sensors.lisp     - Sensor configuration                 │
│  ├── mesh-export.lisp - Mesh export                          │
│  └── main.lisp        - Entry points                         │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                    Output Files                               │
│  - model.urdf     - Robot description                        │
│  - meshes/*.stl   - Link meshes                              │
└─────────────────────────────────────────────────────────────┘
```

## Build Process

### C++ Bridge

The C++ bridge is built using CMake:

```batch
mkdir build && cd build
cmake ..\bridge -G "Visual Studio 17 2022" -A x64
cmake --build . --config Release
```

This produces:
- `creo_bridge.dll` - The bridge library
- `creo_bridge.lib` - Import library

### Lisp Library

The Lisp library is loaded via ASDF:

```lisp
(pushnew #P"/path/to/cl-creo2urdf/" asdf:*central-registry*)
(asdf:load-system :cl-creo2urdf)
```

## Key Data Structures

### Joint Types

The following Creo constraint types are mapped to URDF joint types:

| Creo Constraint | Type ID | URDF Joint |
|-----------------|---------|------------|
| Pin             | 21      | revolute   |
| Slider          | 12      | prismatic  |
| Ball            | 14      | spherical* |
| Fixed/Weld      | 5, 16   | fixed      |

*Spherical joints are expanded to three revolute joints with zero-mass intermediate links.

### Transform Convention

All transforms use 4x4 homogeneous matrices:

```
[ R  t ]
[ 0  1 ]
```

Where:
- R is a 3x3 rotation matrix
- t is a 3x1 translation vector

### URDF Coordinate System

URDF uses the ROS coordinate convention:
- X: forward
- Y: left
- Z: up

## Extension Points

### Adding New Joint Types

1. Add the type mapping in `creo-ffi.lisp`:
   ```lisp
   (defconstant +creo-joint-<type>+ <id>)
   ```

2. Update the conversion in `creo-ffi.lisp`:
   ```lisp
   (case joint-type
     ...
     (+creo-joint-<type>+ :<urdf-type>))
   ```

3. Handle in `joint.lisp` if special processing is needed.

### Adding New Sensors

1. Add sensor type in `utils.lisp`:
   ```lisp
   (defparameter +sensor-type-<type>+ :<type>)
   ```

2. Add XML generation in `urdf-generator.lisp`:
   ```lisp
   (defun generate-<type>-sensor (...) ...)
   ```

3. Update parsing in `sensors.lisp`.

### Custom Mesh Export

To add support for additional mesh formats:

1. Add format identifier in `utils.lisp`.
2. Implement export function in `mesh-export.lisp`:
   ```lisp
   (defun export-<format> (model output-file quality)
     ...)
   ```
3. Add C++ bridge function in `creo_bridge.cpp`.

## Testing

Run the test suite:

```lisp
(asdf:test-system :cl-creo2urdf)
```

Or directly:

```lisp
(fiveam:run! :cl-creo2urdf/tests)
```

## Debugging

### Enable Verbose Logging

Modify `print-to-message-window` in `utils.lisp` to output more details:

```lisp
(defun print-to-message-window (message &optional (level :info))
  (format t "[DEBUG] ~A: ~A~%" level message)
  ...)
```

### Inspect ElementTree

To debug ElementTree parsing:

```lisp
;; In creo-ffi.lisp, add debug output
(defun feature-get-joint-info (feat)
  (format t "Processing feature: ~A~%" feat)
  ...)
```

## Common Issues

### Issue: "Failed to load Creo Bridge"

**Cause**: DLL not found or missing dependencies.

**Solution**:
1. Ensure `creo_bridge.dll` is in PATH or same directory as Lisp
2. Install Visual Studio C++ redistributables
3. Verify Creo installation path

### Issue: "No active Creo model"

**Cause**: Creo not running or no model loaded.

**Solution**:
1. Start Creo Parametric
2. Load an assembly before running export

### Issue: Joint type not recognized

**Cause**: Unsupported constraint type in assembly.

**Solution**:
1. Use only Pin, Slider, Ball, or Fixed constraints
2. Add support for new type (see "Extension Points")

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests
5. Submit a pull request

## License

BSD-3-Clause License - see LICENSE file for details.
