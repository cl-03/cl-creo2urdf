;;; cl-creo2urdf.asd -- ASDF system definition for Creo to URDF exporter

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(asdf:defsystem #:cl-creo2urdf
  :version "0.1.0"
  :author "Author"
  :license "BSD-3-Clause"
  :description "Export Creo Parametric mechanisms to URDF format"
  :long-description "A pure Common Lisp implementation of a Creo Toolkit plugin
  that exports robot mechanisms from Creo Parametric assemblies to URDF format,
  supporting revolute, prismatic, fixed, and spherical joints, along with
  sensors, collision geometries, and mesh export."
  :serial t
  :components ((:file "package")
               (:module src
                :serial t
                :components
                ((:file "utils")
                 (:file "transform")
                 (:file "creo-ffi")
                 (:file "element-tree")
                 (:file "joint")
                 (:file "link")
                 (:file "sensors")
                 (:file "mesh-export")
                 (:file "config")
                 (:file "urdf-generator")
                 (:file "main"))))
  :in-order-to ((test-op (test-op #:cl-creo2urdf/tests)))
  :depends-on (:cffi :trivial-features))

(asdf:defsystem #:cl-creo2urdf/tests
  :description "Test suite for cl-creo2urdf"
  :author "Author"
  :license "BSD-3-Clause"
  :depends-on (:cl-creo2urdf :fiveam)
  :components ((:module tests
                        :components
                        ((:file "package")
                         (:file "tests"))))
  :perform (test-op (o c)
                     (symbol-call :fiveam :run!
                                  (symbol-call :cl-creo2urdf/tests :suite))))
