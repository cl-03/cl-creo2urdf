;;; package.lisp -- Package definition for cl-creo2urdf

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(defpackage #:cl-creo2urdf
  (:nicknames #:c2u)
  (:use #:common-lisp #:cffi)
  (:export
   ;; Main entry point
   #:run-creo2urdf
   #:export-assembly-to-urdf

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

   ;; Joint types
   #:joint-type
   #:joint-type-revolute
   #:joint-type-prismatic
   #:joint-type-fixed
   #:joint-type-spherical

   ;; Error conditions
   #:creo-error
   #:export-error
   #:configuration-error))
