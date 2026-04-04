# API Reference

This document provides API reference for the cl-creo2urdf Common Lisp library.

## Package

```lisp
(defpackage #:cl-creo2urdf
  (:nicknames #:c2u)
  (:use #:common-lisp #:cffi))
```

## Main Entry Points

### run-creo2urdf

```lisp
(defun run-creo2urdf (&key yaml-file csv-file output-path)
```

**Description**: Main entry point for URDF export. Can be called from within Creo Toolkit session or standalone.

**Parameters**:
- `yaml-file` (string): Path to YAML configuration file
- `csv-file` (string): Path to CSV joint parameters file
- `output-path` (string): Directory for output files

**Returns**: T on success, signals error on failure

**Example**:
```lisp
(cl-creo2urdf:run-creo2urdf
  :yaml-file "config.yaml"
  :csv-file "joints.csv"
  :output-path "output/")
```

### export-assembly-to-urdf

```lisp
(defun export-assembly-to-urdf (assembly-model config csv-data output-path)
```

**Description**: Export a Creo assembly to URDF format.

**Parameters**:
- `assembly-model` (pointer): Creo model handle
- `config` (export-config): Configuration structure
- `csv-data` (hash-table): Joint parameters from CSV
- `output-path` (string): Output directory

**Returns**: T on success

### batch-export

```lisp
(defun batch-export (assembly-path yaml-path csv-path output-path)
```

**Description**: Batch mode export without GUI.

**Parameters**:
- `assembly-path` (string): Path to Creo assembly file
- `yaml-path` (string): Path to YAML configuration
- `csv-path` (string): Path to CSV joint parameters
- `output-path` (string): Output directory

**Returns**: T on success, NIL on failure

## Configuration Functions

### load-config

```lisp
(defun load-config (yaml-path csv-path)
```

**Description**: Load configuration from YAML and CSV files.

**Returns**: Multiple values: `(config csv-data)`

### parse-yaml-file

```lisp
(defun parse-yaml-file (file-path)
```

**Description**: Parse a YAML configuration file.

**Returns**: Hash table with configuration

### parse-csv-file

```lisp
(defun parse-csv-file (file-path)
```

**Description**: Parse a CSV file into a hash table.

**Returns**: Hash table keyed by joint name

## Creo FFI Functions

### Initialization

```lisp
(defun load-creo-bridge (&optional path)
(defun unload-creo-bridge ()
(defun creo-bridge-initialize ()
(defun creo-bridge-shutdown ()
(defun creo-is-running ()
```

### Model Access

```lisp
(defun get-current-model ()
(defun model-get-type (model)
(defun model-get-name (model)
(defun model-is-assembly (model)
(defun model-is-part (model)
```

### Assembly Operations

```lisp
(defun assembly-get-components (asm)
(defun get-component-model (component)
(defun get-component-transform (component)
```

### Mass Properties

```lisp
(defun solid-get-mass-property (model)
```

**Returns**: plist with `:mass`, `:volume`, `:center-of-gravity`, `:inertia-tensor`

### Mesh Export

```lisp
(defun export-mesh (model output-file &key format quality csys-name)
```

**Parameters**:
- `format`: `:stl-binary`, `:stl-ascii`, or `:step`
- `quality`: Integer 1-10
- `csys-name`: Optional coordinate system name

## Transform Functions

### Constructors

```lisp
(defun make-transform (&optional rotation translation)
(defun identity-transform ()
(defun copy-transform (tf)
(defun make-transform-from-rpy (roll pitch yaw x y z)
```

### Operations

```lisp
(defun transform-multiply (tf1 tf2)
(defun transform-inverse (tf)
(defun transform-point (tf point)
(defun transform-direction (tf direction)
```

### RPY Conversion

```lisp
(defun rpy-to-rotation (roll pitch yaw)
(defun rotation-to-rpy (rot)
```

## URDF Generation

### Model Construction

```lisp
(defun create-urdf-model (&key name)
(defun add-link-to-model (model link)
(defun add-joint-to-model (model joint)
(defun add-sensor-to-model (model sensor)
(defun add-xml-blob-to-model (model blob)
```

### XML Generation

```lisp
(defun generate-urdf (model &key precision)
(defun generate-link (link &optional precision)
(defun generate-joint (joint &optional precision)
(defun generate-sensor (sensor &optional precision)
```

### File Output

```lisp
(defun write-urdf-to-file (model file-path &key precision)
```

## Structures

### export-config

```lisp
(defstruct export-config
  (robot-name "model" :type string)
  (rename-map (make-hash-table :test 'equal) :type hash-table)
  (warnings-are-fatal t :type boolean)
  (urdf-numerical-precision -1 :type integer)
  (origin-xyz #(0.0d0 0.0d0 0.0d0) :type array)
  (origin-rpy #(0.0d0 0.0d0 0.0d0) :type array)
  (scale #(1.0d0 1.0d0 1.0d0) :type array)
  (mesh-format "stl_binary" :type string)
  (export-meshes t :type boolean)
  (assigned-masses (make-hash-table) :type hash-table)
  (assigned-inertias (make-hash-table) :type hash-table)
  (sensors nil :type list)
  (xml-blobs nil :type list))
```

### urdf-model

```lisp
(defstruct urdf-model
  (name "robot" :type string)
  (links (make-hash-table) :type hash-table)
  (joints (make-hash-table) :type hash-table)
  (materials (make-hash-table) :type hash-table)
  (sensors nil :type list)
  (xml-blobs nil :type list))
```

### urdf-link

```lisp
(defstruct urdf-link
  (name "" :type string)
  (inertia (make-spatial-inertia) :type spatial-inertia)
  (visuals nil :type list)
  (collisions nil :type list))
```

### urdf-joint

```lisp
(defstruct urdf-joint
  (name "" :type string)
  (type :unknown :type keyword)
  (parent-link "" :type string)
  (child-link "" :type string)
  (origin (identity-transform) :type transform)
  (axis (vector 1.0d0 0.0d0 0.0d0) :type array)
  (limits nil :type (or null joint-limits))
  (dynamics nil :type (or null joint-dynamics))
```

### spatial-inertia

```lisp
(defstruct spatial-inertia
  (mass 0.0d0 :type double-float)
  (com #(0.0d0 0.0d0 0.0d0) :type array)
  (inertia-tensor #2A((0.0d0 0.0d0 0.0d0) ...) :type array))
```

### joint-limits

```lisp
(defstruct joint-limits
  (lower 0.0d0 :type double-float)
  (upper 0.0d0 :type double-float)
  (effort 0.0d0 :type double-float)
  (velocity 0.0d0 :type double-float))
```

### joint-dynamics

```lisp
(defstruct joint-dynamics
  (damping 0.0d0 :type double-float)
  (friction 0.0d0 :type double-float))
```

## Error Conditions

### creo-error

```lisp
(define-condition creo-error (error)
  ((message :initarg :message :reader error-message)
   (creo-error-code :initarg :error-code :reader error-code)))
```

### export-error

```lisp
(define-condition export-error (error)
  ((message :initarg :message :reader error-message)
   (details :initarg :details :reader error-details)))
```

### configuration-error

```lisp
(define-condition configuration-error (error)
  ((message :initarg :message :reader error-message)
   (file-path :initarg :file-path :reader error-file-path)))
```

## Constants

### Joint Types

```lisp
(defconstant +creo-joint-none+ -1)
(defconstant +creo-joint-revolute+ 21)
(defconstant +creo-joint-prismatic+ 12)
(defconstant +creo-joint-spherical+ 14)
(defconstant +creo-joint-fixed+ 5)
```

### Error Codes

```lisp
(defconstant +creo-ok+ 0)
(defconstant +creo-error-general+ -1)
(defconstant +creo-error-not-found+ -2)
(defconstant +creo-error-invalid-input+ -3)
(defconstant +creo-error-no-session+ -4)
(defconstant +creo-error-no-model+ -5)
(defconstant +creo-error-feature-unsupported+ -6)
(defconstant +creo-error-export-failed+ -7)
```

### Math Constants

```lisp
(defconstant +epsilon+ 1e-12)
(defconstant +rad2deg+ (/ 180.0 pi))
(defconstant +deg2rad+ (/ pi 180.0))
(defconstant +gravity-z+ -9.81)
```

## Utility Functions

```lisp
(defun print-to-message-window (message &optional level)
(defun clamp (value min-val max-val)
(defun lerp (a b t)
(defun near-zero? (value &optional epsilon)
(defun normalize-vector (vec)
(defun xml-escape (string)
(defun format-double (num &optional precision)
```

---
Last updated: 2024-04-04
