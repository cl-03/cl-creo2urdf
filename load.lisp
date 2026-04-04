;;; load.lisp -- Load script for cl-creo2urdf
;;;
;;; This script loads all dependencies and source files for cl-creo2urdf.
;;; It works around SBCL 2.5.8+ strict warning handling that causes ASDF
;;; compilation to fail despite the code compiling correctly.
;;;
;;; Usage:
;;;   sbcl --load load.lisp
;;;
;;; Or from within SBCL:
;;;   (load "load.lisp")

;; Load Quicklisp if available
(let ((quicklisp-init (merge-pathnames "quicklisp/setup.lisp"
                                       (user-homedir-pathname))))
  (when (probe-file quicklisp-init)
    (load quicklisp-init)))

;; Load dependencies
(ql:quickload :cffi :silent t)
(ql:quickload :trivial-features :silent t)
(ql:quickload :uiop :silent t)

;; Get the directory of this load script (cl-creo2urdf root)
(defparameter *cl-creo2urdf-root*
  (directory-namestring *load-truename*))

;; Load package first
(load (merge-pathnames "package.lisp" *cl-creo2urdf-root*))

;; Load source files in order
(dolist (src '("src/utils.lisp"
               "src/transform.lisp"
               "src/creo-ffi.lisp"
               "src/element-tree.lisp"
               "src/joint.lisp"
               "src/link.lisp"
               "src/sensors.lisp"
               "src/mesh-export.lisp"
               "src/config.lisp"
               "src/urdf-generator.lisp"
               "src/xacro-output.lisp"
               "src/sdf-output.lisp"
               "src/main.lisp"))
  (load (merge-pathnames src *cl-creo2urdf-root*)))

(format t "~%========================================~%")
(format t "CL-CREO2URDF loaded successfully!~%")
(format t "Package: ~A~%" (find-package :cl-creo2urdf))
(format t "========================================~%")
