;;; src/mesh-export.lisp -- Mesh export functionality

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; Mesh export structures
;;; ============================================================================

(defstruct mesh-export-options
  "Options for mesh export."
  (format "stl_binary" :type string)
  (quality 3 :type integer)
  (scale #(1.0d0 1.0d0 1.0d0) :type (simple-array double-float (3)))
  (string-to-remove "" :type string)
  (force-lowercase nil :type boolean)
  (filename-format "%s" :type string))

;;; ============================================================================
;;; Mesh format support
;;; ============================================================================

(defun get-mesh-extension (format)
  "Get file extension for mesh format."
  (case (intern (string-upcase format) :keyword)
    (:STL_BINARY ".stl")
    (:STL_ASCII ".stl")
    (:STEP ".stp")
    (otherwise ".stl")))

(defun supported-mesh-formats ()
  "Return list of supported mesh formats."
  '("stl_binary" "stl_ascii" "step"))

;;; ============================================================================
;;; Mesh export functions
;;; ============================================================================

(defun export-mesh (model-handle mesh-name output-path options)
  "Export a mesh from a Creo model.

   MODEL-HANDLE: Foreign pointer to Creo model
   MESH-NAME: Name for the mesh file
   OUTPUT-PATH: Directory to export to
   OPTIONS: Mesh export options

   Returns the path to the exported mesh file."
  (let* ((format (mesh-export-options-format options))
         (extension (get-mesh-extension format))
         (quality (mesh-export-options-quality options))
         (string-to-remove (mesh-export-options-string-to-remove options))
         (force-lowercase (mesh-export-options-force-lowercase options))
         (filename-format (mesh-export-options-filename-format options)))

    ;; Process mesh name
    (let ((processed-name mesh-name))
      ;; Remove string if specified
      (when (and string-to-remove (> (length string-to-remove) 0))
        (setf processed-name (remove-substring processed-name string-to-remove)))

      ;; Force lowercase if specified
      (when force-lowercase
        (setf processed-name (to-lowercase processed-name)))

      ;; Apply filename format
      (let ((final-name (format filename-format processed-name)))
        (unless (string= extension "")
          (setf final-name (concatenate 'string final-name extension)))

        ;; Full output path
        (let ((output-file (merge-pathnames output-path final-name)))
          ;; Export based on format
          (case (intern (string-upcase format) :keyword)
            (:STL_BINARY
             (export-stl-binary model-handle output-file quality))
            (:STL_ASCII
             (export-stl-ascii model-handle output-file quality))
            (:STEP
             (export-step model-handle output-file))
            (otherwise
             (error 'export-error
                    :message (format nil "Unsupported mesh format: ~A" format)))))

          ;; Sanitize binary STL if needed
          (when (string= format "stl_binary")
            (sanitize-stl-file output-file))

          output-file)))))

(defun export-stl-binary (model-handle output-file quality)
  "Export mesh as binary STL.

   In actual implementation, this would call Creo's export API:
   pfcSTLBinaryExportInstructions.Create(mesh_transform)
   component_handle.Export(output_file, export_instructions)"
  (declare (ignore model-handle output-file quality))
  ;; Placeholder - actual implementation requires Creo Toolkit calls
  (print-to-message-window (format nil "Would export binary STL to ~A" output-file) :info))

(defun export-stl-ascii (model-handle output-file quality)
  "Export mesh as ASCII STL.

   In actual implementation:
   pfcSTLASCIIExportInstructions.Create(mesh_transform)
   component_handle.Export(output_file, export_instructions)"
  (declare (ignore model-handle output-file quality))
  (print-to-message-window (format nil "Would export ASCII STL to ~A" output-file) :info))

(defun export-step (model-handle output-file)
  "Export mesh as STEP file.

   In actual implementation:
   component_handle.ExportIntf3D(output_file, pfcExportType::pfcEXPORT_STEP)"
  (declare (ignore model-handle output-file))
  (print-to-message-window (format nil "Would export STEP to ~A" output-file) :info))

(defun sanitize-stl-file (stl-file-path)
  "Replace the first 5 bytes of a binary STL file with 'robot'.

   This is necessary to avoid accidental parsing of binary STL
   as ASCII STL by some parsers. Binary STL files start with 'solid'
   which can confuse parsers.

   See: https://github.com/mesh-iit/creo2urdf/issues/16"
  (with-open-file (stream stl-file-path
                          :direction :io
                          :element-type '(unsigned-byte 8)
                          :if-exists :modify)
    (let ((header (make-array 5 :element-type '(unsigned-byte 8)
                              :initial-contents
                              (mapcar #'char-code (coerce "robot" 'list)))))
      (write-sequence header stream)
      (finish-output stream))))

;;; ============================================================================
;;; Mesh geometry creation
;;; ============================================================================

(defun create-mesh-geometry (filename &key (scale #(1.0d0 1.0d0 1.0d0)))
  "Create a mesh geometry structure."
  (make-mesh-geometry
   :filename filename
   :scale scale))

(defun create-primitive-geometry (type &key size radius length)
  "Create a primitive geometry structure."
  (make-primitive-geometry
   :type type
   :size size
   :radius radius
   :length length))

;;; ============================================================================
;;; Collision geometry
;;; ============================================================================

(defun create-collision-from-config (collision-config)
  "Create collision geometry from configuration."
  (let* ((shape (gethash "shape" collision-config))
         (origin-str (gethash "origin" collision-config))
         (origin (if origin-str
                     (parse-origin-string origin-str)
                     (identity-transform))))
    (make-collision-geometry
     :primitive (case (intern (string-upcase shape) :keyword)
                  (:box
                   (let ((size (gethash "size" collision-config)))
                     (create-primitive-geometry :box :size size)))
                  (:cylinder
                   (create-primitive-geometry :cylinder
                                              :radius (gethash "radius" collision-config)
                                              :length (gethash "length" collision-config)))
                  (:sphere
                   (create-primitive-geometry :sphere
                                              :radius (gethash "radius" collision-config))))
     :origin origin)))

(defun parse-origin-string (str)
  "Parse origin string 'x y z r p y' to transform."
  (let ((values (mapcar #'read-from-string (split-string str #\Space))))
    (when (= (length values) 6)
      (make-transform-from-rpy (nth 3 values) (nth 4 values) (nth 5 values)
                               (nth 0 values) (nth 1 values) (nth 2 values)))))

;;; ============================================================================
;;; Visual geometry
;;; ============================================================================

(defun create-visual-from-mesh (mesh-file transform material)
  "Create visual geometry from mesh."
  (make-visual-geometry
   :mesh (create-mesh-geometry mesh-file)
   :origin transform
   :material material))

;;; ============================================================================
;;; Material handling
;;; ============================================================================

(defun create-material (name color)
  "Create a material with RGBA color."
  (make-material
   :name name
   :color (if (listp color)
              (coerce color '(simple-array double-float (4)))
              color)))

(defun get-default-material ()
  "Get default gray material."
  (create-material "default" #(0.5d0 0.5d0 0.5d0 1.0d0)))
