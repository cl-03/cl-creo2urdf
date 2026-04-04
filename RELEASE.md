# Release Checklist

## Pre-release

- [ ] Verify all source files compile without errors
- [ ] Run test suite: `(asdf:test-system :cl-creo2urdf)`
- [ ] Update version number in:
  - `cl-creo2urdf.asd`
  - `CHANGELOG.md`
  - `installer/Creo2UrdfInstaller/Program.cs` (if applicable)
- [ ] Review CHANGELOG.md for completeness
- [ ] Update README.md if new features added

## Build Verification

- [ ] Build C++ bridge with CMake
- [ ] Verify creo_bridge.dll is created
- [ ] Test install.bat script
- [ ] Verify installer builds (if .NET SDK available)

## Installation Testing

- [ ] Fresh install on test machine
- [ ] Verify Creo plugin appears in ribbon
- [ ] Test export with sample assembly
- [ ] Verify URDF output is valid

## Documentation

- [ ] README.md is up to date
- [ ] QUICKSTART.md reflects current workflow
- [ ] DEVELOPERS.md documents new features
- [ ] Example configs are valid

## Release Artifacts

Build the following for release:

1. **Source archive**:
   ```
   cl-creo2urdf-0.1.0.zip
   ```

2. **Pre-built DLL** (optional):
   ```
   creo_bridge.dll
   ```

3. **Windows installer** (if .NET SDK available):
   ```
   Creo2UrdfInstaller.exe
   ```

## Release Notes Template

```markdown
## cl-creo2urdf 0.1.0

### New Features
- Feature 1
- Feature 2

### Bug Fixes
- Fix 1
- Fix 2

### Breaking Changes
- None (or list changes)

### Installation
1. Download cl-creo2urdf-0.1.0.zip
2. Run install.bat
3. Restart Creo

### Files
- cl-creo2urdf-0.1.0.zip (source)
- Creo2UrdfInstaller.exe (Windows installer)
```

## Post-release

- [ ] Create GitHub release
- [ ] Upload release artifacts
- [ ] Announce release
- [ ] Update any related documentation
