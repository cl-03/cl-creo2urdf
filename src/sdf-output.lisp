;;; src/sdf-output.lisp -- Gazebo SDF output support (Improvement #7)

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

;;; Note: This is a framework for future SDF export support.
;;; Full SDF implementation would require significant additional work.

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; SDF Generation utilities (Framework)
;;; ============================================================================

;; SDF (Simulation Description Format) is Gazebo's native format.
;; It supports:
;; - Multiple robots in a single file
;; - Nested models
;; - More complex physics parameters
;; - Sensors with Gazebo-specific parameters
;; - Plugins for custom functionality

(defun generate-sdf (model &key (precision 8))
  "Generate SDF XML from a model structure.

   MODEL: URDF model structure
   PRECISION: Number of decimal places for floating point values

   Note: This is a simplified SDF generator. Full SDF support would
   require handling:
   - SDFormat version selection (1.4, 1.5, 1.6, 1.7, 1.8, 1.9)
   - Multiple <model> elements
   - Nested models
   - Joint aliases
   - More complex physics parameters

   References:
   - http://sdformat.org/
   - http://gazebosim.org/tutorials?tut=ros_gzplugins"
  (with-output-to-string (s)
    ;; XML declaration
    (format s "<?xml version=\"1.0\"?>~%")

    ;; SDF root element with version
    (format s "<sdf version=\"1.7\">~%")

    ;; Model element
    (format s "  <model name=\"~A\">~%" (xml-escape (urdf-model-name model)))

    ;; Links
    (format s "~%    <!-- Links -->~%")
    (maphash (lambda (name link)
               (format s "~A~%" (generate-sdf-link link precision)))
             (urdf-model-links model))

    ;; Joints
    (format s "~%    <!-- Joints -->~%")
    (maphash (lambda (name joint)
               (format s "~A~%" (generate-sdf-joint joint precision)))
             (urdf-model-joints model))

    ;; Close model and sdf
    (format s "  </model>~%")
    (format s "</sdf>~%")))

(defun generate-sdf-link (link &optional (precision 8))
  "Generate SDF XML for a link element."
  (with-output-to-string (s)
    (format s "    <link name=\"~A\">~%" (xml-escape (urdf-link-name link)))

    ;; Inertial
    (let ((inertia (urdf-link-inertia link)))
      (format s "      <inertial>~%")
      (format s "        <mass>~A</mass>~%"
              (format-double (spatial-inertia-mass inertia) precision))

      ;; Pose (position of center of mass)
      (format s "        <pose>~A ~A ~A 0 0 0</pose>~%"
              (format-double (aref (spatial-inertia-com inertia) 0) precision)
              (format-double (aref (spatial-inertia-com inertia) 1) precision)
              (format-double (aref (spatial-inertia-com inertia) 2) precision))

      ;; Inertia matrix
      (format s "        <inertia>~%")
      (format s "          <ixx>~A</ixx>~%"
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 0 0) precision))
      (format s "          <ixy>~A</ixy>~%"
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 0 1) precision))
      (format s "          <ixz>~A</ixz>~%"
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 0 2) precision))
      (format s "          <iyy>~A</iyy>~%"
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 1 1) precision))
      (format s "          <iyz>~A</iyz>~%"
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 1 2) precision))
      (format s "          <izz>~A</izz>~%"
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 2 2) precision))
      (format s "        </inertia>~%")
      (format s "      </inertial>~%"))

    ;; Collision
    (when (urdf-link-collisions link)
      (dolist (collision (urdf-link-collisions link))
        (format s "~A~%" (generate-sdf-collision collision precision))))

    ;; Visual
    (when (urdf-link-visuals link)
      (dolist (visual (urdf-link-visuals link))
        (format s "~A~%" (generate-sdf-visual visual precision))))

    (format s "    </link>~%")))

(defun generate-sdf-joint (joint &optional (precision 8))
  "Generate SDF XML for a joint element."
  (with-output-to-string (s)
    (format s "    <joint name=\"~A\" type=\"~A\">~%"
            (xml-escape (urdf-joint-name joint))
            (urdf-to-sdf-joint-type (urdf-joint-type joint)))

    ;; Parent
    (format s "      <parent>~A</parent>~%"
            (xml-escape (urdf-joint-parent-link joint)))

    ;; Child
    (format s "      <child>~A</child>~%"
            (xml-escape (urdf-joint-child-link joint)))

    ;; Pose
    (let ((origin (urdf-joint-origin joint)))
      (format s "      <pose>~A ~A ~A ~A ~A ~A</pose>~%"
              (format-double (aref (transform-translation origin) 0) precision)
              (format-double (aref (transform-translation origin) 1) precision)
              (format-double (aref (transform-translation origin) 2) precision)
              (let ((rpy (rotation-to-rpy (transform-rotation origin))))
                (format nil "~A ~A ~A"
                        (format-double (aref rpy 0) precision)
                        (format-double (aref rpy 1) precision)
                        (format-double (aref rpy 2) precision)))))

    ;; Axis
    (when (member (urdf-joint-type joint) '(:revolute :prismatic :continuous))
      (let ((axis (urdf-joint-axis joint)))
        (format s "      <axis>~%")
        (format s "        <xyz>~A ~A ~A</xyz>~%"
                (format-double (aref axis 0) precision)
                (format-double (aref axis 1) precision)
                (format-double (aref axis 2) precision))
        (when (urdf-joint-limits joint)
          (let ((limits (urdf-joint-limits joint)))
            (format s "        <limit>~%")
            (format s "          <lower>~A</lower>~%"
                    (format-double (joint-limits-lower limits) precision))
            (format s "          <upper>~A</upper>~%"
                    (format-double (joint-limits-upper limits) precision))
            (format s "        </limit>~%")))
        (format s "      </axis>~%")))

    (format s "    </joint>~%")))

(defun urdf-to-sdf-joint-type (urdf-type)
  "Convert URDF joint type to SDF joint type."
  (case urdf-type
    (:revolute "revolute")
    (:continuous "continuous")
    (:prismatic "prismatic")
    (:fixed "fixed")
    (:floating "ball")      ; SDF doesn't have floating, use ball
    (:planar "planar")
    (:spherical "ball")
    (otherwise "fixed")))

(defun generate-sdf-collision (collision &optional (precision 8))
  "Generate SDF XML for a collision element."
  ;; Simplified - full implementation would handle more geometry types
  (generate-collision collision precision))

(defun generate-sdf-visual (visual &optional (precision 8))
  "Generate SDF XML for a visual element."
  ;; Simplified - full implementation would handle Gazebo materials
  (generate-visual visual precision))

;;; ============================================================================
;;; Export function
;;; ============================================================================

(defun export-to-sdf (model output-path &key (precision 8))
  "Export URDF model to SDF file.

   MODEL: URDF model structure
   OUTPUT-PATH: Path for output file
   PRECISION: Number of decimal places

   Note: This is a basic SDF exporter. For complex robots, consider
   using Gazebo's urdf2sdf tool or maintaining a separate SDF file.

   Returns the path to the generated file."
  (let ((sdf-file (merge-pathnames output-path "model.sdf")))
    (with-open-file (out sdf-file :direction :output :if-exists :supersede)
      (format out "~A" (generate-sdf model :precision precision)))
    (print-to-message-window (format nil "SDF exported to: ~A" sdf-file) :info)
    sdf-file))

;;; ============================================================================
;;; Note on SDF vs URDF
;;; ============================================================================
;;;
;;; SDF advantages over URDF:
;;; 1. Multiple robots in a single file
;;; 2. Nested models (sub-models)
;;; 3. More complete physics parameters (friction, damping, etc.)
;;; 4. Better sensor support
;;; 5. Plugin system for custom functionality
;;; 6. World file integration
;;;
;;; SDF disadvantages:
;;; 1. Less widely used in ROS ecosystem
;;; 2. More complex syntax
;;; 3. Less tool support (no RViz native support)
;;;
;;; Recommendation:
;;; - Use URDF for ROS integration and RViz visualization
;;; - Use SDF for Gazebo-only simulations with complex requirements
;;; - Consider maintaining both if you need advanced Gazebo features
;;;
;;; ============================================================================
