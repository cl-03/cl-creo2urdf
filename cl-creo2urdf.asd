;;; cl-creo2urdf.asd -- ASDF system definition for Creo to URDF exporter

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(asdf:defsystem #:cl-creo2urdf
  :version "0.1.0"
  :author "cl-creo2urdf Authors"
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
                 (:file "xacro-output")
                 (:file "sdf-output")
                 (:file "main"))))
  :depends-on (:cffi :trivial-features :uiop)
  :in-order-to ((test-op (test-op #:cl-creo2urdf/tests))))

(asdf:defsystem #:cl-creo2urdf/tests
  :description "Test suite for cl-creo2urdf"
  :author "Author"
  :license "BSD-3-Clause"
  :depends-on (:cl-creo2urdf :fiveam)
  :components ((:module tests
                        :components
                        ((:file "package")
                         (:file "tests")))))

;; Define test method separately to avoid ASDF version issues
;; Use standard CL functions instead of symbol-call
(defmethod asdf:perform ((o asdf:test-op) (c (eql (asdf:find-system :cl-creo2urdf/tests))))
  (funcall (find-symbol "RUN!" :fiveam) (funcall (find-symbol "SUITE" :cl-creo2urdf/tests))))
