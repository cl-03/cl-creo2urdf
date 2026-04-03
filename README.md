# cl-creo2urdf

Pure Common Lisp implementation of a Creo Parametric to URDF exporter plugin.

## Overview

This library exports robot mechanisms from Creo Parametric assemblies to URDF (Unified Robot Description Format) format, supporting:

- **Joint types**: Revolute, Prismatic, Fixed, Spherical (expanded to 3 revolute joints)
- **Link properties**: Mass, center of mass, inertia tensor
- **Mesh export**: STL (binary/ASCII), STEP formats
- **Sensors**: Force-torque sensors, IMU, camera, depth, lidar
- **Collision geometry**: Box, cylinder, sphere primitives
- **Configuration**: YAML for export parameters, CSV for joint limits

## Requirements

- Common Lisp implementation (SBCL 2.1+, CCL 1.12+, Allegro CL 10+)
- CFFI library
- Creo Parametric 9.0+ with Toolkit SDK (for runtime usage)
- Windows (for Creo Toolkit DLL access)

## Installation

### Quicklisp

```lisp
(ql:quickload :cl-creo2urdf)
```

### Manual

1. Clone this repository
2. Ensure CFFI is available
3. Load the system:

```lisp
(asdf:load-system :cl-creo2urdf)
```

## Usage

### From REPL

```lisp
(use-package :cl-creo2urdf)

;; Export with file paths
(run-creo2urdf :yaml-file "path/to/config.yaml"
               :csv-file "path/to/joints.csv"
               :output-path "path/to/output/")

;; Demo export (uses example files)
(demo-export)
```

### From Creo Toolkit Session

When loaded as a Creo Toolkit plugin:

1. Load the assembly mechanism in Creo
2. Click the Creo2UrDF button in the ribbon
3. Select YAML configuration file
4. Select CSV joint parameters file
5. Select output directory

### Batch Mode

```lisp
;; Command-line batch export
(batch-export "assembly.asm" "config.yaml" "joints.csv" "output/")
```

## Configuration

### YAML File Format

```yaml
# Robot name in URDF
robotName: "my_robot"

# Rename elements
rename:
  BAR--BAR_LONGER: joint1
  BAR_2--BAR: joint2

# Include other YAML files
includes: [subconfig.yaml]

# Treatment of warnings
warningsAreFatal: true

# Numerical precision (1-15 decimal places)
urdfNumericalPrecision: 8

# Root link and origin
root: "base_link"
originXYZ: [0.0, 0.0, 0.0]
originRPY: [0.0, 0.0, 0.0]

# Mesh export
exportMeshes: true
meshFormat: "stl_binary"
meshQuality: 3
filenameformat: "%s"
forcelowercase: false
stringToRemoveFromMeshFileName: "_prt"

# Scale factors (e.g., mm to m)
scale: [0.001, 0.001, 0.001]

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

forceTorqueSensors:
  - jointName: joint1
    sensorName: ft_sensor_1
    frame: sensor
```

### CSV File Format

```csv
joint_name,lower_limit,upper_limit,velocity_limit,effort_limit,damping,friction
joint1,-180,180,10.0,100.0,0.1,0.05
joint2,-90,90,5.0,50.0,0.05,0.02
```

**Columns:**
- `joint_name`: Name of the joint (required)
- `lower_limit`: Lower position limit in degrees (revolute) or meters (prismatic)
- `upper_limit`: Upper position limit
- `velocity_limit`: Velocity limit (rad/s or m/s)
- `effort_limit`: Effort limit (Nm or N)
- `damping`: Damping coefficient
- `friction`: Friction coefficient

## Architecture

```
cl-creo2urdf/
├── cl-creo2urdf.asd      # ASDF system definition
├── package.lisp          # Package exports
├── src/
│   ├── utils.lisp        # Utilities, constants, error handling
│   ├── transform.lisp    # Coordinate transformations
│   ├── creo-ffi.lisp     # CFFI bindings for Creo Toolkit
│   ├── element-tree.lisp # ElementTree parsing for joints
│   ├── joint.lisp        # Joint handling
│   ├── link.lisp         # Link and inertia handling
│   ├── sensors.lisp      # Sensor configuration
│   ├── mesh-export.lisp  # Mesh export (STL, STEP)
│   ├── config.lisp       # YAML/CSV parsing
│   ├── urdf-generator.lisp # URDF XML generation
│   └── main.lisp         # Entry points
├── tests/
│   ├── package.lisp      # Test package
│   └── tests.lisp        # FiveAM tests
└── examples/
    └── 2bars/            # Example configuration
```

## API Reference

### Main Functions

- `run-creo2urdf` - Main export function
- `export-assembly-to-urdf` - Export assembly to URDF
- `batch-export` - Batch mode export

### Configuration

- `load-config` - Load YAML and CSV configuration
- `parse-yaml-file` - Parse YAML file
- `parse-csv-file` - Parse CSV file

### Transform

- `make-transform` - Create transform
- `identity-transform` - Create identity transform
- `transform-multiply` - Multiply transforms
- `transform-inverse` - Invert transform
- `transform-point` - Transform point by transform
- `make-transform-from-rpy` - Create transform from RPY angles

### URDF Generation

- `create-urdf-model` - Create URDF model structure
- `generate-urdf` - Generate URDF XML string
- `write-urdf-to-file` - Write URDF to file

## Testing

```lisp
;; Run test suite
(asdf:test-system :cl-creo2urdf)

;; Or directly
(cl-creo2urdf/tests:run-all-tests)
```

## Limitations

- **Creo Toolkit dependency**: Requires valid Creo installation and Toolkit license for runtime usage
- **Joint types**: Currently supports only Revolute, Prismatic, Fixed, and Spherical joints
- **Ball joints**: Expanded to 3 revolute joints with zero-mass intermediate links (URDF limitation)
- **Platform**: Windows only (Creo Toolkit availability)

## License

BSD-3-Clause License

## References

- [Creo Toolkit Documentation](https://support.ptc.com/help/creo_toolkit/)
- [URDF Specification](http://wiki.ros.org/urdf/XML)
- [iDynTree URDF Export](https://github.com/robotology/idyntree)
- Original C++ implementation: [mesh-iit/creo2urdf](https://github.com/mesh-iit/creo2urdf)

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests
5. Submit a pull request

## Maintainers

This is a Common Lisp reimplementation of the original C++ creo2urdf project.
