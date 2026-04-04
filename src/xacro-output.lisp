;;; src/xacro-output.lisp -- Xacro output support (Improvement #6)

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; Xacro generation utilities
;;; ============================================================================

(defun generate-xacro (model &key (precision 8) (use-properties t))
  "Generate Xacro XML from a model structure.

   MODEL: URDF model structure
   PRECISION: Number of decimal places for floating point values
   USE-PROPERTIES: If true, use xacro:property for reusable values

   Xacro is an XML macro language that extends URDF with:
   - Properties (variables)
   - Mathematical expressions
   - Macros for reusable components
   - Conditional inclusion
   - File inclusion"
  (with-output-to-string (s)
    ;; XML declaration
    (format s "<?xml version=\"1.0\"?>~%")

    ;; Xacro root element
    (format s "<robot xmlns:xacro=\"http://www.ros.org/wiki/xacro\" name=\"~A\">~%"
            (xml-escape (urdf-model-name model)))

    ;; Properties section (if enabled)
    (when use-properties
      (format s "~%  <!-- Properties -->~%")
      (generate-xacro-properties model s precision))

    ;; Materials
    (when (urdf-model-materials model)
      (format s "~%  <!-- Materials -->~%")
      (maphash (lambda (name material)
                 (format s "~A~%" (generate-xacro-material material)))
               (urdf-model-materials model)))

    ;; Links
    (format s "~%  <!-- Links -->~%")
    (maphash (lambda (name link)
               (format s "~A~%" (generate-xacro-link link precision)))
             (urdf-model-links model))

    ;; Joints
    (format s "~%  <!-- Joints -->~%")
    (maphash (lambda (name joint)
               (format s "~A~%" (generate-xacro-joint joint precision)))
             (urdf-model-joints model))

    ;; Sensors
    (when (urdf-model-sensors model)
      (format s "~%  <!-- Sensors -->~%")
      (dolist (sensor (urdf-model-sensors model))
        (format s "~A~%" (generate-xacro-sensor sensor precision))))

    ;; Gazebo elements
    (when (urdf-model-gazebo-elements model)
      (format s "~%  <!-- Gazebo elements -->~%")
      (dolist (gazebo-el (urdf-model-gazebo-elements model))
        (format s "~A~%" gazebo-el)))

    ;; XML blobs
    (when (urdf-model-xml-blobs model)
      (format s "~%  <!-- Custom XML -->~%")
      (dolist (blob (urdf-model-xml-blobs model))
        (format s "~A~%" blob)))

    ;; Close robot element
    (format s "</robot>~%")))

(defun generate-xacro-properties (model stream precision)
  "Generate xacro:property definitions for reusable values."
  (let ((links (urdf-model-links model)))
    ;; Define mass properties as properties
    (maphash (lambda (name link)
               (let ((inertia (urdf-link-inertia link)))
                 (format stream "  <xacro:property name=\"~A_mass\" value=\"~A\"/>~%"
                         name (format-double (spatial-inertia-mass inertia) precision))
                 (format stream "  <xacro:property name=\"~A_ixx\" value=\"~A\"/>~%"
                         name (format-double (aref (spatial-inertia-inertia-tensor inertia) 0 0) precision))
                 (format stream "  <xacro:property name=\"~A_iyy\" value=\"~A\"/>~%"
                         name (format-double (aref (spatial-inertia-inertia-tensor inertia) 1 1) precision))
                 (format stream "  <xacro:property name=\"~A_izz\" value=\"~A\"/>~%"
                         name (format-double (aref (spatial-inertia-inertia-tensor inertia) 2 2) precision))))
             links)))

(defun generate-xacro-link (link &optional (precision 8))
  "Generate Xacro XML for a link element."
  (with-output-to-string (s)
    (format s "<link name=\"~A\">~%" (xml-escape (urdf-link-name link)))

    ;; Inertial using properties
    (let ((inertia (urdf-link-inertia link)))
      (format s "  <inertial>~%")
      (format s "    <mass value=\"${~A_mass}\"/>~%" (urdf-link-name link))
      (format s "    <origin xyz=\"~A ~A ~A\"/>~%"
              (format-double (aref (spatial-inertia-com inertia) 0) precision)
              (format-double (aref (spatial-inertia-com inertia) 1) precision)
              (format-double (aref (spatial-inertia-com inertia) 2) precision))
      (format s "    <inertia ixx=\"${~A_ixx}\" ixy=\"0\" ixz=\"0\"~%"
              (urdf-link-name link))
      (format s "             iyy=\"${~A_iyy}\" iyz=\"0\"~%"
              (urdf-link-name link))
      (format s "             izz=\"${~A_izz}\"/>~%"
              (urdf-link-name link))
      (format s "  </inertial>~%"))

    ;; Visual
    (when (urdf-link-visuals link)
      (dolist (visual (urdf-link-visuals link))
        (format s "~A" (generate-xacro-visual visual precision))))

    ;; Collision
    (when (urdf-link-collisions link)
      (dolist (collision (urdf-link-collisions link))
        (format s "~A" (generate-xacro-collision collision precision))))

    (format s "</link>")))

(defun generate-xacro-joint (joint &optional (precision 8))
  "Generate Xacro XML for a joint element."
  ;; Similar to URDF, but could use xacro macros for joint families
  (generate-joint joint precision))

(defun generate-xacro-visual (visual &optional (precision 8))
  "Generate Xacro XML for a visual element."
  (generate-visual visual precision))

(defun generate-xacro-collision (collision &optional (precision 8))
  "Generate Xacro XML for a collision element."
  (generate-collision collision precision))

(defun generate-xacro-sensor (sensor &optional (precision 8))
  "Generate Xacro XML for a sensor element."
  (generate-sensor sensor precision))

(defun generate-xacro-material (material)
  "Generate Xacro XML for a material element."
  (generate-material material))

;;; ============================================================================
;;; Xacro macro generation
;;; ============================================================================

(defun generate-link-macro (link-name &key has-visual has-collision)
  "Generate a xacro:macro definition for a link type.

   This is useful for robots with repeated link structures."
  (format nil
    "  <xacro:macro name=\"~A_link\" params=\"name parent *origin\">
    <link name=\"${name}\">
      <xacro:insert_block name=\"origin\"/>
      <inertial>
        <mass value=\"${mass}\"/>
        <inertia ixx=\"${ixx}\" ixy=\"0\" ixz=\"0\"
                 iyy=\"${iyy}\" iyz=\"0\"
                 izz=\"${izz}\"/>
      </inertial>~@[
      <visual>
        <geometry>
          <mesh filename=\"package://meshes/${name}.stl\"/>
        </geometry>
      </visual>~]~@[
      <collision>
        <geometry>
          <box size=\"0.1 0.1 0.1\"/>
        </geometry>
      </collision>~]
    </link>
  </xacro:macro>"
    link-name
    (if has-visual t nil)
    (if has-collision t nil)))

;;; ============================================================================
;;; Export function
;;; ============================================================================

(defun export-to-xacro (model output-path &key (precision 8) (use-properties t))
  "Export URDF model to Xacro file.

   MODEL: URDF model structure
   OUTPUT-PATH: Path for output file
   PRECISION: Number of decimal places
   USE-PROPERTIES: Use xacro:property for mass properties

   Returns the path to the generated file."
  (let ((xacro-file (merge-pathnames output-path "model.xacro")))
    (with-open-file (out xacro-file :direction :output :if-exists :supersede)
      (format out "~A" (generate-xacro model :precision precision :use-properties use-properties)))
    (print-to-message-window (format nil "Xacro exported to: ~A" xacro-file) :info)
    xacro-file))
