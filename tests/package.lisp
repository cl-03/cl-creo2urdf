;;; tests/package.lisp -- Test package definition

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(defpackage #:cl-creo2urdf/tests
  (:use #:common-lisp #:fiveam)
  (:export #:suite))

(in-package #:cl-creo2urdf/tests)

(def-suite suite
  :description "Test suite for cl-creo2urdf")
