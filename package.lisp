;;; package.lisp -- Package definition for cl-creo2urdf

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(defpackage #:cl-creo2urdf
  (:nicknames #:c2u)
  (:use #:common-lisp #:cffi)
  (:export
   ;; Main entry points
   #:run-creo2urdf
   #:export-assembly-to-urdf
   #:batch-export

   ;; Configuration
   #:*creo-install-path*
   #:*working-directory*
   #:*output-directory*

   ;; Export options
   #:make-export-options
   #:export-options-yaml-file
   #:export-options-csv-file
   #:export-options-output-path
   #:export-options-robot-name
   #:export-options-mesh-format
   #:export-options-export-meshes
   #:export-options-warnings-are-fatal
   #:export-options-export-xacro          ; Improvement #6
   #:export-options-xacro-use-properties ; Improvement #6

   ;; Xacro export (Improvement #6)
   #:export-to-xacro
   #:generate-xacro

   ;; SDF export (Improvement #7)
   #:export-to-sdf
   #:generate-sdf

   ;; Joint types
   #:joint-type
   #:joint-type-revolute
   #:joint-type-prismatic
   #:joint-type-fixed
   #:joint-type-spherical
   #:joint-type-continuous

   ;; Creo constraint constants (Improvement #1)
   #:+creo-constraint-pin+
   #:+creo-constraint-slider+
   #:+creo-constraint-ball+
   #:+creo-constraint-fixed+
   #:+creo-constraint-weld+
   #:+creo-constraint-cylinder+

   ;; Error conditions
   #:creo-error
   #:export-error
   #:configuration-error

   ;; Testing utilities
   #:test-yaml-parser
   #:test-csv-parser
   #:demo-export

   ;; URDF structures
   #:make-urdf-model #:urdf-model-name #:urdf-model-links #:urdf-model-joints #:urdf-model-materials
   #:make-urdf-link #:urdf-link-name #:urdf-link-inertia #:urdf-link-visuals #:urdf-link-collisions
   #:make-urdf-joint #:urdf-joint-name #:urdf-joint-type #:urdf-joint-parent-link #:urdf-joint-child-link
   #:make-joint-limits #:joint-limits-lower #:joint-limits-upper #:joint-limits-effort #:joint-limits-velocity
   #:make-spatial-inertia #:spatial-inertia-mass #:spatial-inertia-com #:spatial-inertia-inertia-tensor
   #:identity-transform
   #:generate-urdf))
