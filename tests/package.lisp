;;; tests/package.lisp -- Test package definition

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(defpackage #:cl-creo2urdf/tests
  (:use #:common-lisp #:fiveam)
  (:export #:run-all-tests #:suite))

(in-package #:cl-creo2urdf/tests)

(def-suite :cl-creo2urdf/tests
  :description "Test suite for cl-creo2urdf")

(defun suite ()
  "Return the test suite."
  :cl-creo2urdf/tests)
