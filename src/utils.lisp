;;; src/utils.lisp -- Utility functions and constants

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; Constants
;;; ============================================================================

(defconstant +epsilon+ 1e-12
  "Small positive value used for numerical precision comparisons.")

(defconstant +rad2deg+ (/ 180.0 pi)
  "Conversion factor from radians to degrees.")

(defconstant +deg2rad+ (/ pi 180.0)
  "Conversion factor from degrees to radians.")

(defconstant +gravity-z+ -9.81
  "Standard gravitational acceleration in the z-direction (m/s^2).")

;;; ============================================================================
;;; Log levels
;;; ============================================================================

(defconstant +log-level-none+ 0
  "Default log level. Does not show an icon.")
(defconstant +log-level-info+ 1
  "Informational log level.")
(defconstant +log-level-warn+ 2
  "Warning log level. Can exit the plugin if warningsAreFatal is set to true.")
(defconstant +log-level-prompt+ 3
  "Prompt level: opens a user input form.")

(defun print-to-message-window (message &optional (level :info))
  "Print a message to the Creo message window.
   In batch mode, this outputs to standard output."
  (let ((prefix (case level
                  (:info "[INFO] ")
                  (:warn "[WARN] ")
                  (:prompt "[PROMPT] ")
                  (otherwise ""))))
    (format t "~A~A~%" prefix message)
    (finish-output)))

;;; ============================================================================
;;; Joint type enumeration (symbols for internal use)
;;; ============================================================================

;; Joint types as symbols - actual Creo values would come from CFFI
(defparameter +joint-type-none+ :none)
(defparameter +joint-type-revolute+ :revolute)
(defparameter +joint-type-prismatic+ :prismatic)
(defparameter +joint-type-spherical+ :spherical)
(defparameter +joint-type-fixed+ :fixed)

;;; ============================================================================
;;; Shape types for collision geometry
;;; ============================================================================

(defparameter +shape-type-box+ :box)
(defparameter +shape-type-cylinder+ :cylinder)
(defparameter +shape-type-sphere+ :sphere)
(defparameter +shape-type-none+ :none)

(defun shape-type-to-string (shape-type)
  "Convert shape-type enum to URDF string representation."
  (case shape-type
    (:box "box")
    (:cylinder "cylinder")
    (:sphere "sphere")
    (:none "empty")
    (otherwise (error "Unknown shape type: ~A" shape-type))))

;;; ============================================================================
;;; Sensor types
;;; ============================================================================

(defparameter +sensor-type-none+ :none)
(defparameter +sensor-type-accelerometer+ :accelerometer)
(defparameter +sensor-type-gyroscope+ :gyroscope)
(defparameter +sensor-type-camera+ :camera)
(defparameter +sensor-type-depth+ :depth)
(defparameter +sensor-type-ray+ :ray)
(defparameter +sensor-type-rgbd-camera+ :rgbd-camera)

(defun sensor-type-to-string (sensor-type)
  "Convert sensor-type enum to URDF string representation."
  (case sensor-type
    (:accelerometer "accelerometer")
    (:gyroscope "gyroscope")
    (:camera "camera")
    (:depth "depth")
    (:ray "gpu_lidar")
    (:rgbd-camera "rgbd_camera")
    (otherwise (error "Unknown sensor type: ~A" sensor-type))))

(defun sensor-type-to-gazebo-string (sensor-type)
  "Convert sensor-type enum to Gazebo URDF string representation."
  (case sensor-type
    ((:accelerometer :gyroscope) "imu")
    (:camera "camera")
    (:depth "depth")
    (:ray "gpu_lidar")
    (:rgbd-camera "rgbd_camera")
    (otherwise (error "Unknown sensor type: ~A" sensor-type))))

;;; ============================================================================
;;; Math utilities
;;; ============================================================================

(defun clamp (value min-val max-val)
  "Clamp VALUE between MIN-VAL and MAX-VAL."
  (max min-val (min max-val value)))

(defun lerp (a b t)
  "Linear interpolation between A and B by factor T."
  (+ a (* t (- b a))))

(defun near-zero? (value &optional (epsilon +epsilon+))
  "Check if VALUE is close to zero within EPSILON."
  (< (abs value) epsilon))

(defun normalize-vector (vec)
  "Normalize a 3-element vector."
  (let ((magnitude (sqrt (+ (* (aref vec 0) (aref vec 0))
                            (* (aref vec 1) (aref vec 1))
                            (* (aref vec 2) (aref vec 2))))))
    (if (near-zero? magnitude)
        (make-array 3 :initial-element 0.0d0)
        (map 'vector (lambda (x) (/ x magnitude)) vec))))

(defun compute-unit-vector-from-axis (start-point end-point)
  "Compute the unit vector from a line axis defined by two points."
  (let* ((dx (- (aref end-point 0) (aref start-point 0)))
         (dy (- (aref end-point 1) (aref start-point 1)))
         (dz (- (aref end-point 2) (aref start-point 2)))
         (module (sqrt (+ (* dx dx) (* dy dy) (* dz dz)))))
    (if (near-zero? module)
        (make-array 3 :initial-element 0.0d0)
        (vector (/ dx module) (/ dy module) (/ dz module)))))

;;; ============================================================================
;;; String utilities
;;; ============================================================================

(defun string-to-keyword (str)
  "Convert a string to a keyword, handling common transformations."
  (intern (string-upcase str) :keyword))

(defun keyword-to-string (kw)
  "Convert a keyword to a lowercase string."
  (string-downcase (symbol-name kw)))

(defun remove-substring (str substring)
  "Remove all occurrences of SUBSTRING from STR."
  (let ((start (search substring str)))
    (if start
        (concatenate 'string
                     (subseq str 0 start)
                     (subseq str (+ start (length substring))))
        str)))

(defun to-lowercase (str)
  "Convert string to lowercase."
  (string-downcase str))

(defun extract-folder-path (file-path)
  "Extract the folder path from a file path."
  (let ((last-sep (position #\\ file-path :from-end t)))
    (if last-sep
        (subseq file-path 0 (1+ last-sep))
        "")))

(defun format-file-path (path)
  "Normalize file path separators."
  (substitute #\\ #\/ path))

;;; ============================================================================
;;; File utilities
;;; ============================================================================

(defun file-exists-p (path)
  "Check if a file exists."
  (probe-file path))

(defun directory-exists-p (path)
  "Check if a directory exists."
  (and (probe-file path)
       (uiop:directory-pathname-p (probe-file path))))

(defun ensure-directory (path)
  "Ensure a directory exists, creating it if necessary."
  (unless (directory-exists-p path)
    (uiop:ensure-directories-exist path)))

;;; ============================================================================
;;; Error conditions
;;; ============================================================================

(define-condition creo-error (error)
  ((message :initarg :message :reader error-message)
   (creo-error-code :initarg :error-code :initform nil :reader error-code))
  (:report (lambda (condition stream)
             (format stream "Creo error: ~A~@[ (error code: ~A)~]"
                     (error-message condition)
                     (error-code condition)))))

(define-condition export-error (error)
  ((message :initarg :message :reader error-message)
   (details :initarg :details :initform nil :reader error-details))
  (:report (lambda (condition stream)
             (format stream "Export error: ~A~@[~%Details: ~A~]"
                     (error-message condition)
                     (error-details condition)))))

(define-condition configuration-error (error)
  ((message :initarg :message :reader error-message)
   (file-path :initarg :file-path :initform nil :reader error-file-path))
  (:report (lambda (condition stream)
             (format stream "Configuration error: ~A~@[ in file: ~A~]"
                     (error-message condition)
                     (error-file-path condition)))))
