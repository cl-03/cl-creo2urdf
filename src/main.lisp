;;; src/main.lisp -- Main entry point for cl-creo2urdf

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; Export options structure
;;; ============================================================================

(defstruct export-options
  "Options for URDF export."
  (yaml-file "" :type string)
  (csv-file "" :type string)
  (output-path "" :type string)
  (robot-name "model" :type string)
  (mesh-format "stl_binary" :type string)
  (export-meshes t :type boolean)
  (warnings-are-fatal t :type boolean)
  (numerical-precision 8 :type integer)
  (export-xacro nil :type boolean)  ; Improvement #6: Xacro support
  (xacro-use-properties t :type boolean))

;;; ============================================================================
;;; Main entry points
;;; ============================================================================

(defun run-creo2urdf (&key yaml-file csv-file output-path)
  "Main entry point for Creo2UrDF export.

   Can be called from within Creo Toolkit session or standalone.

   YAML-FILE: Path to YAML configuration file
   CSV-FILE: Path to CSV joint parameters file
   OUTPUT-PATH: Directory for output files"

  (print-to-message-window "cl-creo2urdf: Starting export...")

  (handler-case
      (progn
        ;; Load configuration
        (multiple-value-bind (config csv-data)
            (load-config yaml-file csv-file)

          ;; Get current model from Creo session
          (let ((model (get-current-model)))
            (unless model
              (error 'creo-error :message "No active Creo model"))

            ;; Process assembly and export
            (export-assembly model config csv-data output-path))))

    (creo-error (e)
      (print-to-message-window (format nil "Creo error: ~A" (error-message e)) :warn)
      (when (export-options-warnings-are-fatal e)
        (error e)))

    (export-error (e)
      (print-to-message-window (format nil "Export error: ~A" (error-message e)) :warn)
      (error e))

    (error (e)
      (print-to-message-window (format nil "Unexpected error: ~A" e) :warn)
      (error e))))

(defun export-assembly-to-urdf (assembly-model config csv-data output-path)
  "Export a Creo assembly to URDF format."
  (print-to-message-window (format nil "Exporting assembly: ~A"
                                   (get-model-name assembly-model)))

  ;; Initialize data structures
  (let* ((joint-info-map (make-hash-table :test 'equal))
         (link-info-map (make-hash-table :test 'equal))
         (exported-frame-info-map (make-hash-table :test 'equal))
         (assigned-inertias (export-config-assigned-inertias config))
         (assigned-collisions (export-config-assigned-collision-geometry config))
         (sensorizer (make-sensorizer))
         (urdf-model (create-urdf-model :name (export-config-robot-name config))))

    ;; Read sensors from config
    (read-sensors-from-config sensorizer config)
    (read-ft-sensors-from-config sensorizer config)

    ;; Process assembly tree
    (process-assembly-tree assembly-model
                           joint-info-map
                           link-info-map
                           config
                           assigned-inertias
                           assigned-collisions)

    ;; Validate inertias before creating URDF links (Improvement #2)
    (let ((assigned-masses-hash (make-hash-table :test 'equal)))
      ;; Convert assigned-masses list to hash table
      (when (export-config-assigned-masses config)
        (maphash (lambda (k v)
                   (setf (gethash k assigned-masses-hash) v))
                 (export-config-assigned-masses config)))
      (validate-all-inertias link-info-map assigned-inertias assigned-masses-hash))

    ;; Create URDF links from link info
    (maphash (lambda (name link-info)
               (let ((link (create-link-from-info link-info
                                                  assigned-inertias
                                                  assigned-collisions)))
               (add-link-to-model urdf-model link)))
             link-info-map)

    ;; Create URDF joints from joint info
    (maphash (lambda (name joint-info)
               (let ((joint (create-joint-from-info joint-info
                                                    (joint-info-parent-link-name joint-info)
                                                    (joint-info-child-link-name joint-info))))
                 (add-joint-to-model urdf-model joint)))
             joint-info-map)

    ;; Add sensors
    (dolist (sensor (sensorizer-sensors sensorizer))
      (add-sensor-to-model urdf-model sensor))

    ;; Add XML blobs
    (when (export-config-xml-blobs config)
      (dolist (blob (export-config-xml-blobs config))
        (add-xml-blob-to-model urdf-model blob)))

    ;; Add Gazebo pose if origin is set
    (let ((origin-xyz (export-config-origin-xyz config))
          (origin-rpy (export-config-origin-rpy config)))
      (when (or (/= (aref origin-xyz 0) 0.0d0)
                (/= (aref origin-xyz 1) 0.0d0)
                (/= (aref origin-xyz 2) 0.0d0)
                (/= (aref origin-rpy 0) 0.0d0)
                (/= (aref origin-rpy 1) 0.0d0)
                (/= (aref origin-rpy 2) 0.0d0))
        (let ((gazebo-pose (format nil "<gazebo><pose>~A ~A ~A ~A ~A ~A</pose></gazebo>"
                                   (aref origin-xyz 0) (aref origin-xyz 1) (aref origin-xyz 2)
                                   (aref origin-rpy 0) (aref origin-rpy 1) (aref origin-rpy 2))))
          (add-xml-blob-to-model urdf-model gazebo-pose))))

    ;; Write URDF to file
    (let ((urdf-file (merge-pathnames output-path "model.urdf")))
      (write-urdf-to-file urdf-model urdf-file
                          :precision (export-config-urdf-numerical-precision config))

      ;; Validate URDF file (Improvement #4)
      (when (validate-urdf-file urdf-file)
        (print-to-message-window "URDF validation passed." :info)))

    ;; Export Xacro if requested (Improvement #6)
    (when (export-options-export-xacro config)
      (let ((xacro-file (merge-pathnames output-path "model.xacro")))
        (export-to-xacro urdf-model xacro-file
                         :precision (export-config-urdf-numerical-precision config)
                         :use-properties (export-options-xacro-use-properties config))))

    (print-to-message-window "Export completed successfully!")))

(defun process-assembly-tree (assembly joint-info-map link-info-map config
                              assigned-inertias assigned-collisions)
  "Recursively process assembly tree to extract joints and links."
  ;; Get assembly components
  (let ((components (list-assembly-components assembly)))
    (dolist (comp components)
      (let* ((comp-model (get-component-model comp))
             (comp-name (get-model-name comp-model))
             (comp-type (get-model-type comp-model)))

        ;; Skip skeleton models
        (when (model-is-skeleton comp-model)
          (print-to-message-window (format nil "Skipping skeleton: ~A" comp-name) :info)
          (loop-finish))

        ;; Process sub-assemblies recursively
        (if (eq comp-type :assembly)
            (process-assembly-tree comp-model
                                   joint-info-map
                                   link-info-map
                                   config
                                   assigned-inertias
                                   assigned-collisions)

            ;; Process part
            (progn
              ;; Get element tree and extract joint info
              (let ((feat (get-component-feature comp)))
                (when feat
                  (make-element-tree-manager feat joint-info-map)))

              ;; Get mass properties and create link
              (let* ((mass-props (get-solid-mass-properties comp-model))
                     (transform (get-component-transform comp))
                     (link-frame (get-link-frame-name comp-model config))
                     (link-info (make-link-info
                                 :name comp-name
                                 :model-handle comp-model
                                 :root-asm-h-link-frame transform
                                 :link-frame-name link-frame)))

                (setf (gethash comp-name link-info-map) link-info))))))))

(defun export-part-mesh (model-handle mesh-name output-path config)
  "Export mesh for a part and return visual geometry."
  (let* ((export-meshes (export-config-export-meshes config))
         (mesh-format (export-config-mesh-format config))
         (mesh-quality (export-config-mesh-quality config))
         (string-to-remove (export-config-mesh-string-to-remove config))
         (force-lowercase (export-config-mesh-force-lowercase config))
         (filename-format (export-config-mesh-filename-format config))
         (scale (export-config-scale config)))

    ;; Create export options
    (let ((options (make-mesh-export-options
                    :format mesh-format
                    :quality mesh-quality
                    :string-to-remove string-to-remove
                    :force-lowercase force-lowercase
                    :filename-format filename-format
                    :scale scale)))

      ;; Export mesh if enabled
      (when export-meshes
        (handler-case
            (let ((mesh-path (export-mesh model-handle mesh-name output-path options)))
              ;; Create visual geometry from exported mesh
              (make-visual-geometry
               :mesh (make-mesh-geometry
                      :filename (namestring mesh-path)
                      :scale scale)
               :origin (identity-transform)
               :material (get-default-material)))
          (error (e)
            (print-to-message-window (format nil "Failed to export mesh for ~A: ~A"
                                             mesh-name e) :warn)
            nil))))))

(defun list-assembly-components (assembly)
  "List components in an assembly.
   Placeholder for actual Creo Toolkit call."
  (declare (ignore assembly))
  nil)

(defun get-component-model (component)
  "Get model from component.
   Placeholder for actual Creo Toolkit call."
  (declare (ignore component))
  nil)

(defun get-component-feature (component)
  "Get feature from component.
   Placeholder for actual Creo Toolkit call."
  (declare (ignore component))
  nil)

(defun get-component-transform (component)
  "Get transform of component.
   Placeholder for actual Creo Toolkit call."
  (declare (ignore component))
  (identity-transform))

(defun get-link-frame-name (model config)
  "Get link frame name from model or config.
   Placeholder for actual implementation."
  (declare (ignore model config))
  "")

(defun model-is-skeleton (model)
  "Check if model is a skeleton.
   Placeholder for actual Creo Toolkit call."
  (declare (ignore model))
  nil)

;;; ============================================================================
;;; URDF Validation (Improvement #4)
;;; ============================================================================

(defun validate-urdf-file (urdf-path)
  "Validate a URDF file using external check_urdf tool or internal validation.

   Returns T if valid, NIL if invalid or validation tool not available.

   This is Improvement #4 from the verification report."
  (handler-case
      (progn
        ;; Try to use ROS check_urdf tool if available
        #+unix
        (let ((exit-code (uiop:run-program `("check_urdf" ,(namestring urdf-path))
                                           :ignore-error-status t)))
          (if (zerop exit-code)
              (progn
                (print-to-message-window "ROS check_urdf validation: PASSED" :info)
                t)
              (progn
                (print-to-message-window "ROS check_urdf validation: FAILED" :warn)
                nil)))

        ;; On Windows, try to find check_urdf in PATH
        #+win32
        (let ((exit-code (uiop:run-program `("check_urdf" ,(namestring urdf-path))
                                           :ignore-error-status t)))
          (if (zerop exit-code)
              (progn
                (print-to-message-window "ROS check_urdf validation: PASSED" :info)
                t)
              (progn
                (print-to-message-window "ROS check_urdf validation: FAILED (tool may not be in PATH)" :warn)
                nil)))

        ;; Fallback: basic internal validation
        (validate-urdf-basic urdf-path))

    (error (e)
      (print-to-message-window (format nil "URDF validation error: ~A" e) :warn)
      ;; Fall back to basic validation
      (validate-urdf-basic urdf-path))))

(defun validate-urdf-basic (urdf-path)
  "Perform basic URDF validation without external tools.

   Checks:
   1. File exists and is readable
   2. File contains XML declaration
   3. File contains <robot> root element
   4. File contains at least one <link> element
   5. File contains at least one <joint> element (for multi-link robots)"
  (let ((errors nil)
        (warnings nil))

    ;; Check file exists
    (unless (probe-file urdf-path)
      (push (format nil "URDF file does not exist: ~A" urdf-path) errors)
      (return-from validate-urdf-basic nil))

    ;; Read and validate content
    (with-open-file (in urdf-path :direction :input)
      (let ((content (make-string (file-length in) :element-type 'character)))
        (read-sequence content in)

        ;; Check XML declaration
        (unless (search "<?xml" content :test #'char-equal)
          (push "Missing XML declaration" errors))

        ;; Check robot element
        (unless (search "<robot" content :test #'char-equal)
          (push "Missing <robot> root element" errors))

        ;; Check for at least one link
        (unless (search "<link" content :test #'char-equal)
          (push "No <link> elements found" errors))

        ;; Check for inertia elements (warning)
        (unless (search "<inertia" content :test #'char-equal)
          (push "No <inertia> elements found - links may have no mass properties" warnings))

        ;; Check for joint (warning for single-link robots)
        (unless (search "<joint" content :test #'char-equal)
          (push "No <joint> elements found - this may be a single-link robot" warnings))))

    ;; Report results
    (when errors
      (print-to-message-window "===== URDF Basic Validation Errors =====" :warn)
      (dolist (err errors)
        (print-to-message-window err :warn))
      (return-from validate-urdf-basic nil))

    (when warnings
      (print-to-message-window "===== URDF Basic Validation Warnings =====" :warn)
      (dolist (warn warnings)
        (print-to-message-window warn :warn)))

    (print-to-message-window "URDF basic validation: PASSED" :info)
    t))

;;; ============================================================================
;;; Batch mode
;;; ============================================================================

(defun batch-export (assembly-path yaml-path csv-path output-path)
  "Batch mode export without GUI.

   Can be called from command line or script."
  (print-to-message-window "Running in batch mode")
  (print-to-message-window (format nil "Assembly: ~A" assembly-path))
  (print-to-message-window (format nil "YAML: ~A" yaml-path))
  (print-to-message-window (format nil "CSV: ~A" csv-path))
  (print-to-message-window (format nil "Output: ~A" output-path))

  ;; In batch mode, we would need to:
  ;; 1. Initialize Creo session
  ;; 2. Retrieve assembly model
  ;; 3. Run export
  ;; 4. Clean up and exit

  (handler-case
      (progn
        ;; This would require Creo session initialization
        (print-to-message-window "Batch mode requires Creo session" :warn)
        nil)
    (error (e)
      (print-to-message-window (format nil "Batch export failed: ~A" e) :warn)
      nil)))

;;; ============================================================================
;;; ProToolkit callbacks
;;; ============================================================================

;; These functions would be called by Creo when the DLL is loaded/unloaded

(defun protk-initialize ()
  "Called when ProToolkit DLL is loaded by Creo."
  (print-to-message-window "cl-creo2urdf: Initializing ProToolkit")
  (initialize-protk)
  0)

(defun protk-finalize ()
  "Called when ProToolkit DLL is unloaded by Creo."
  (print-to-message-window "cl-creo2urdf: Finalizing ProToolkit")
  (finalize-protk))

;; Command action listener callback
(defun on-creo2urdf-command ()
  "Called when user clicks Creo2UrDF button in Creo UI."
  (handler-case
      (run-creo2urdf)
    (error (e)
      (print-to-message-window (format nil "Command failed: ~A" e) :warn)
      -1)))

;;; ============================================================================
;;; REPL utilities
;;; ============================================================================

(defun demo-export ()
  "Demo export function for testing in REPL."
  (print-to-message-window "Demo export - would prompt for files")
  ;; In actual use, this would open file dialogs
  (let ((yaml-file "examples/2bars/2bars.yaml")
        (csv-file "examples/2bars/2bars.csv")
        (output-path "output/"))
    (run-creo2urdf :yaml-file yaml-file
                   :csv-file csv-file
                   :output-path output-path)))

(defun test-yaml-parser ()
  "Test the YAML parser with example file."
  (let ((config (parse-yaml-file "examples/2bars/2bars.yaml")))
    (print-to-message-window "YAML parsed successfully")
    config))

(defun test-csv-parser ()
  "Test the CSV parser with example file."
  (let ((data (parse-csv-file "examples/2bars/2bars.csv")))
    (print-to-message-window "CSV parsed successfully")
    data))
