# cl-creo2urdf

**Pure Common Lisp Creo Parametric to URDF Exporter**

[![License](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](LICENSE)
[![Creo](https://img.shields.io/badge/Creo-9.0%2B-orange.svg)](https://www.ptc.com/en/products/creo)
[![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11-lightgrey.svg)](https://github.com/cl-creo2urdf/cl-creo2urdf)

A pure Common Lisp implementation of a Creo Toolkit plugin that exports robot mechanisms from Creo Parametric assemblies to URDF format.

## Features

- Pure Common Lisp core with CFFI bindings to Creo Toolkit
- Supports revolute, prismatic, spherical, and fixed joints
- Automatic mass property extraction
- Mesh export in STL (binary/ascii) and STEP formats
- Sensor configuration (IMU, camera, force-torque)
- Windows installer for one-click setup
- Customizable YAML/CSV configuration

## Quick Links

- [Installation Guide](INSTALL.md) - Step-by-step installation instructions
- [Quick Start](QUICKSTART.md) - Get started in minutes
- [Documentation](README.md) - Full user documentation
- [Developer Guide](DEVELOPERS.md) - For extending the project
- [Release Notes](RELEASE.md) - Release checklist and notes

## Requirements

- **Creo Parametric 9.0+** with Toolkit SDK
- **Visual Studio 2019/2022** (C++ Desktop workload)
- **CMake 3.15+**
- **Common Lisp** (SBCL, CCL, or Allegro CL)

## Installation

```batch
# Clone repository
git clone https://github.com/cl-creo2urdf/cl-creo2urdf.git
cd cl-creo2urdf

# Run installer
install.bat
```

## Usage

### From Creo UI
1. Open assembly in Creo
2. Click "cl-creo2urdf" tab
3. Click "Export URDF"
4. Select config files and output directory

### From Lisp
```lisp
(asdf:load-system :cl-creo2urdf)
(cl-creo2urdf:run-creo2urdf
  :yaml-file "config.yaml"
  :csv-file "joints.csv"
  :output-path "output/")
```

## Project Structure

```
cl-creo2urdf/
├── src/           # Common Lisp source (11 files)
├── bridge/        # C++ bridge layer
├── installer/     # Windows installer (C#/.NET 8)
├── config/        # Creo plugin configuration
├── tests/         # FiveAM test suite
├── examples/      # Example configs and scripts
└── docs/          # Documentation
```

## License

BSD-3-Clause License - see [LICENSE](LICENSE) for details.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests: `(asdf:test-system :cl-creo2urdf)`
5. Submit a pull request

## Acknowledgments

- Original C++ project: [mesh-iit/creo2urdf](https://github.com/mesh-iit/creo2urdf)
- [URDF Specification](http://wiki.ros.org/urdf/XML)
- [Creo Toolkit Documentation](https://support.ptc.com/help/creo_toolkit/)

---
**Homepage**: https://github.com/cl-creo2urdf/cl-creo2urdf  
**Issues**: https://github.com/cl-creo2urdf/cl-creo2urdf/issues  
**Discussions**: https://github.com/cl-creo2urdf/cl-creo2urdf/discussions
