;;; src/config.lisp -- Configuration file loading (YAML and CSV)

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; Minimal YAML parser
;;; ============================================================================

;; This is a minimal YAML parser for common cases
;; For full YAML support, consider using cl-yaml via Quicklisp

(defclass yaml-parser ()
  ((current-indent :initform 0 :accessor current-indent)
   (current-key :initform nil :accessor current-key)
   (result :initform (make-hash-table :test 'equal) :accessor yaml-result))
  (:documentation "Simple YAML parser for creo2urdf configuration files"))

(defun parse-yaml-file (file-path)
  "Parse a YAML configuration file.
   Returns a nested hash table structure."
  (unless (probe-file file-path)
    (error 'configuration-error
           :message (format nil "File not found: ~A" file-path)
           :file-path file-path))

  (let ((result (make-hash-table :test 'equal))
        (stack (list (cons "" result)))  ; Stack of (indent . hash-table)
        (current-list nil)
        (in-list nil))

    (with-open-file (stream file-path :direction :input)
      (loop for line = (read-line stream nil nil)
            while line
            do (progn
                 ;; Skip empty lines and comments
                 (when (or (string= line "")
                           (char= (char line 0) #\#))
                   (return-from loop))

                 ;; Calculate indentation
                 (let* ((trimmed (string-left-trim '(#\Space #\Tab) line))
                        (indent (- (length line) (length trimmed))))

                   ;; Handle list items
                   (if (and (>= (length trimmed) 2)
                            (char= (char trimmed 0) #\-)
                            (char= (char trimmed 1) #\Space))
                       ;; List item
                       (let ((item-content (subseq trimmed 2)))
                         (unless in-list
                           (setf in-list t)
                           (setf current-list nil))
                         (push item-content current-list))

                       ;; Key-value or nested structure
                       (progn
                         (when in-list
                           ;; Save accumulated list
                           (let ((parent (cdr (car stack))))
                             (setf (gethash (car (last-stack-key stack)) parent)
                                   (nreverse current-list)))
                           (setf in-list nil))

                         ;; Parse key: value
                         (multiple-value-bind (key value)
                             (parse-yaml-key-value trimmed)
                           (when key
                             (let ((parent (cdr (car stack))))
                               (if (and value (not (string= value "")))
                                   ;; Simple key: value
                                   (setf (gethash key parent)
                                         (parse-yaml-value value))
                                   ;; Nested structure - push to stack
                                   (let ((new-hash (make-hash-table :test 'equal)))
                                     (setf (gethash key parent) new-hash)
                                     (push (cons indent new-hash) stack))))))))))))

      ;; Handle any remaining list
      (when in-list
        (let ((parent (cdr (car stack))))
          (setf (gethash (car (last-stack-key stack)) parent)
                (nreverse current-list)))))

    result))

(defun parse-yaml-key-value (line)
  "Parse a YAML line into key and value.
   Returns (values key value)."
  (let ((colon-pos (position #\# line :test (lambda (c) (char= c #\:)))))
    (if colon-pos
        (let* ((key (string-trim '(#\Space #\Tab) (subseq line 0 colon-pos)))
               (value-str (subseq line (1+ colon-pos)))
               (value (string-trim '(#\Space #\Tab) value-str)))
          (values key value))
        (values nil nil))))

(defun parse-yaml-value (value)
  "Parse a YAML value string into appropriate Lisp type."
  (cond
    ;; Boolean
    ((member value '("true" "True" "TRUE") :test #'string=) t)
    ((member value '("false" "False" "FALSE") :test #'string=) nil)

    ;; Null
    ((member value '("null" "~" "") :test #'string=) nil)

    ;; Number
    ((and (>= (length value) 1)
          (or (digit-char-p (char value 0))
              (and (char= (char value 0) #\-)
                   (>= (length value) 2)
                   (digit-char-p (char value 1)))))
     (handler-case
         (if (find #\. value)
             (read-from-string value)
             (parse-integer value))
       (error () value)))

    ;; List inline [a, b, c]
    ((and (char= (char value 0) #\[)
          (char= (char value (1- (length value))) #\]))
     (parse-yaml-inline-list value))

    ;; String (remove quotes if present)
    ((and (>= (length value) 2)
          (or (and (char= (char value 0) #\")
                   (char= (char value (1- (length value))) #\"))
              (and (char= (char value 0) #\')
                   (char= (char value (1- (length value))) #\'))))
     (subseq value 1 (1- (length value))))

    ;; Default: string
    (t value)))

(defun parse-yaml-inline-list (value)
  "Parse an inline YAML list [a, b, c]."
  (let* ((content (subseq value 1 (1- (length value))))
         (items (split-string content #\,)))
    (mapcar (lambda (item)
              (parse-yaml-value (string-trim '(#\Space #\Tab) item)))
            items)))

(defun split-string (str delimiter)
  "Split a string by a delimiter character."
  (loop for i = 0 then (1+ j)
        as j = (position delimiter str :start i)
        collect (subseq str i j)
        while j))

(defun last-stack-key (stack)
  "Get the last key added to the stack top."
  (let ((hash (cdr (car stack))))
    (car (last (hash-table-keys hash)))))

;;; ============================================================================
;;; CSV parser
;;; ============================================================================

(defun parse-csv-file (file-path)
  "Parse a CSV file into a hash table.
   First row is assumed to be headers.
   Returns hash table keyed by joint name, with plist values."
  (unless (probe-file file-path)
    (error 'configuration-error
           :message (format nil "CSV file not found: ~A" file-path)
           :file-path file-path))

  (let ((result (make-hash-table :test 'equal))
        (headers nil))

    (with-open-file (stream file-path :direction :input)
      (loop for line = (read-line stream nil nil)
            while line
            for first-line-p = t then nil
            do (progn
                 (let ((fields (parse-csv-line line)))
                   (if first-line-p
                       ;; First line: headers
                       (setf headers fields)
                       ;; Data line: create plist
                       (let* ((joint-name (first fields))
                              (values (rest fields))
                              (plist nil))
                         ;; Create plist from headers and values
                         (loop for header in (rest headers)
                               for value in values
                               do (push value plist)
                                  (push (string-to-keyword header) plist))
                         (setf (gethash joint-name result) plist)))))))

    result))

(defun parse-csv-line (line)
  "Parse a CSV line into fields.
   Handles quoted fields with embedded commas."
  (let ((fields nil)
        (current-field "")
        (in-quotes nil)
        (chars (coerce line 'list)))

    (loop for char in chars
          do (cond
               ((char= char #\")
                (setf in-quotes (not in-quotes)))

               ((and (char= char #\,) (not in-quotes))
                (push (string-trim '(#\Space) current-field) fields)
                (setf current-field ""))

               (t
                (setf current-field (concatenate 'string current-field
                                                 (string char))))))

    ;; Add last field
    (push (string-trim '(#\Space) current-field) fields)

    (nreverse fields)))

;;; ============================================================================
;;; Configuration structure
;;; ============================================================================

(defstruct export-config
  "Export configuration from YAML file."
  (robot-name "model" :type string)
  (rename-map (make-hash-table :test 'equal) :type hash-table)
  (includes nil :type list)
  (warnings-are-fatal t :type boolean)
  (urdf-numerical-precision -1 :type integer)
  (root nil :type (or null string))
  (origin-xyz #(0.0d0 0.0d0 0.0d0) :type (simple-array double-float (3)))
  (origin-rpy #(0.0d0 0.0d0 0.0d0) :type (simple-array double-float (3)))
  (epsilon 1e-12 :type double-float)
  (link-frames nil :type list)
  (export-all-useradded nil :type boolean)
  (exported-frames nil :type list)
  (filenameformat "%s" :type string)
  (force-lowercase nil :type boolean)
  (scale #(1.0d0 1.0d0 1.0d0) :type (simple-array double-float (3)))
  (string-to-remove "" :type string)
  (assigned-collision-geometry (make-hash-table :test 'equal) :type hash-table)
  (assigned-colors (make-hash-table :test 'equal) :type hash-table)
  (mesh-format "stl_binary" :type string)
  (export-meshes t :type boolean)
  (mesh-quality 3 :type integer)
  (assigned-masses (make-hash-table :test 'equal) :type hash-table)
  (assigned-inertias (make-hash-table :test 'equal) :type hash-table)
  (sensors nil :type list)
  (force-torque-sensors nil :type list)
  (xml-blobs nil :type list))

(defun load-config (yaml-path csv-path)
  "Load configuration from YAML and CSV files."
  (let ((config (make-export-config))
        (yaml-data (parse-yaml-file yaml-path))
        (csv-data (parse-csv-file csv-path)))

    ;; Parse YAML configuration
    (parse-config-into-struct config yaml-data)

    ;; Store CSV data in config (joint limits)
    ;; In a full implementation, this would be merged

    (values config csv-data)))

(defun parse-config-into-struct (config yaml-data)
  "Parse YAML data into the config structure."
  ;; Robot name
  (when (gethash "robotName" yaml-data)
    (setf (export-config-robot-name config)
          (gethash "robotName" yaml-data)))

  ;; Rename map
  (when (gethash "rename" yaml-data)
    (let ((rename-hash (gethash "rename" yaml-data)))
      (when (typep rename-hash 'hash-table)
        (setf (export-config-rename-map config) rename-hash))))

  ;; Warnings are fatal
  (when (gethash "warningsAreFatal" yaml-data)
    (setf (export-config-warnings-are-fatal config)
          (gethash "warningsAreFatal" yaml-data)))

  ;; Scale
  (when (gethash "scale" yaml-data)
    (let ((scale-val (gethash "scale" yaml-data)))
      (when (listp scale-val)
        (setf (export-config-scale config)
              (coerce scale-val '(simple-array double-float (3)))))))

  ;; Origin
  (when (gethash "originXYZ" yaml-data)
    (let ((xyz (gethash "originXYZ" yaml-data)))
      (when (listp xyz)
        (setf (export-config-origin-xyz config)
              (coerce xyz '(simple-array double-float (3)))))))

  (when (gethash "originRPY" yaml-data)
    (let ((rpy (gethash "originRPY" yaml-data)))
      (when (listp rpy)
        (setf (export-config-origin-rpy config)
              (coerce rpy '(simple-array double-float (3)))))))

  ;; Mesh format
  (when (gethash "meshFormat" yaml-data)
    (setf (export-config-mesh-format config)
          (gethash "meshFormat" yaml-data)))

  ;; Export meshes
  (when (gethash "exportMeshes" yaml-data)
    (setf (export-config-export-meshes config)
          (gethash "exportMeshes" yaml-data)))

  ;; Assigned masses
  (when (gethash "assignedMasses" yaml-data)
    (setf (export-config-assigned-masses config)
          (gethash "assignedMasses" yaml-data)))

  ;; Assigned inertias
  (when (gethash "assignedInertias" yaml-data)
    (let ((inertias (gethash "assignedInertias" yaml-data)))
      (when (listp inertias)
        ;; Parse inertia array
        (dolist (inertia inertias)
          (when (typep inertia 'hash-table)
            (let ((link-name (gethash "linkName" inertia))
                  (xx (gethash "xx" inertia))
                  (yy (gethash "yy" inertia))
                  (zz (gethash "zz" inertia)))
              (when link-name
                (setf (gethash link-name (export-config-assigned-inertias config))
                      (vector xx yy zz)))))))))

  config))

;;; ============================================================================
;;; Helper functions
;;; ============================================================================

(defun get-rename (config original-name)
  "Get renamed element name from config."
  (let ((rename-map (export-config-rename-map config)))
    (or (gethash original-name rename-map) original-name)))

(defun hash-table-keys (hash-table)
  "Get all keys from a hash table as a list."
  (let ((keys nil))
    (maphash (lambda (key value)
               (declare (ignore value))
               (push key keys))
             hash-table)
    (nreverse keys)))
