;;; src/urdf-generator.lisp -- URDF XML generation

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; URDF Model structure
;;; ============================================================================

(defstruct urdf-model
  "Complete URDF model structure."
  (name "robot" :type string)
  (links (make-hash-table :test 'equal) :type hash-table)
  (joints (make-hash-table :test 'equal) :type hash-table)
  (materials (make-hash-table :test 'equal) :type hash-table)
  (sensors nil :type list)
  (gazebo-elements nil :type list)
  (xml-blobs nil :type list))

;;; ============================================================================
;;; XML generation utilities
;;; ============================================================================

;; Note: string-replace is defined in utils.lisp with signature (str old new)

(defun xml-escape (string)
  "Escape special XML characters in a string."
  (when string
    (let ((result string))
      (setf result (string-replace result "&" "&amp;"))
      (setf result (string-replace result "<" "&lt;"))
      (setf result (string-replace result ">" "&gt;"))
      (setf result (string-replace result "\"" "&quot;"))
      (setf result (string-replace result "'" "&apos;"))
      result)))

(defun format-double (num &optional (precision 8))
  "Format a double float with specified precision.
   Outputs standard floating-point format (e.g., 1.0, 0.0) for URDF compatibility."
  (cond
    ((integerp num)
     (format nil "~A.0" num))
    ((floatp num)
     ;; Use F format to avoid d0 notation
     (let ((str (format nil "~,VF" precision num)))
       ;; Remove trailing zeros but keep at least one digit after decimal point
       (if (find #\. str)
           (let ((trimmed (string-right-trim '(#\0) str)))
             (cond
               ;; Ensure we have at least one digit after decimal point
               ((char= (char trimmed (1- (length trimmed))) #\.)
                (concatenate 'string trimmed "0"))
               ;; Handle negative zero cases: -0.0, -0, -
               ((string= trimmed "-0.") "-0.0")
               ((string= trimmed "-0") "-0.0")
               ((string= trimmed "-") "0.0")
               (t trimmed)))
           str)))
    (t
     ;; Ensure non-negative zero for very small numbers
     (let ((str (format nil "~,VF" precision num)))
       (if (or (string= str "0.00000000")
               (string= str "-0.00000000"))
           "0.0"
           str)))))

(defun indent-string (str indent)
  "Add indentation to each line of a string."
  (let ((indent-str (make-string indent :initial-element #\Space)))
    (with-output-to-string (s)
      (loop for line = (read-line (make-string-input-stream str) nil)
            while line
            do (format s "~A~A~%" indent-str line)))))

;;; ============================================================================
;;; URDF element generators
;;; ============================================================================

(defun generate-urdf (model &key (precision 8))
  "Generate complete URDF XML from a model structure."
  (with-output-to-string (s)
    ;; XML declaration
    (format s "<?xml version=\"1.0\" encoding=\"utf-8\"?>~%")

    ;; Robot element
    (format s "<robot name=\"~A\">~%" (xml-escape (urdf-model-name model)))

    ;; Materials (defined at top level)
    (when (urdf-model-materials model)
      (format s "~%  <!-- Materials -->~%")
      (maphash (lambda (name material)
                 (format s "~A~%" (generate-material material)))
               (urdf-model-materials model)))

    ;; Links
    (format s "~%  <!-- Links -->~%")
    (maphash (lambda (name link)
               (format s "~A~%" (generate-link link precision)))
             (urdf-model-links model))

    ;; Joints
    (format s "~%  <!-- Joints -->~%")
    (maphash (lambda (name joint)
               (format s "~A~%" (generate-joint joint precision)))
             (urdf-model-joints model))

    ;; Sensors (iDynTree format)
    (when (urdf-model-sensors model)
      (format s "~%  <!-- Sensors -->~%")
      (dolist (sensor (urdf-model-sensors model))
        (format s "~A~%" (generate-sensor sensor precision))))

    ;; Gazebo elements
    (when (urdf-model-gazebo-elements model)
      (format s "~%  <!-- Gazebo elements -->~%")
      (dolist (gazebo-el (urdf-model-gazebo-elements model))
        (format s "~A~%" gazebo-el)))

    ;; XML blobs
    (when (urdf-model-xml-blobs model)
      (format s "~%  <!-- Custom XML blobs -->~%")
      (dolist (blob (urdf-model-xml-blobs model))
        (format s "~A~%" blob)))

    ;; Close robot element
    (format s "</robot>~%")))

(defun generate-link (link &optional (precision 8))
  "Generate XML for a link element."
  (with-output-to-string (s)
    (format s "<link name=\"~A\">~%" (xml-escape (urdf-link-name link)))

    ;; Inertial
    (let ((inertia (urdf-link-inertia link)))
      (format s "  <inertial>~%")
      (format s "    <mass value=\"~A\"/>~%"
              (format-double (spatial-inertia-mass inertia) precision))
      (format s "    <origin xyz=\"~A ~A ~A\"/>~%"
              (format-double (aref (spatial-inertia-com inertia) 0) precision)
              (format-double (aref (spatial-inertia-com inertia) 1) precision)
              (format-double (aref (spatial-inertia-com inertia) 2) precision))
      (format s "    <inertia ixx=\"~A\" ixy=\"~A\" ixz=\"~A\"~%"
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 0 0) precision)
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 0 1) precision)
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 0 2) precision))
      (format s "             iyy=\"~A\" iyz=\"~A\"~%"
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 1 1) precision)
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 1 2) precision))
      (format s "             izz=\"~A\"/>~%"
              (format-double (aref (spatial-inertia-inertia-tensor inertia) 2 2) precision))
      (format s "  </inertial>~%"))

    ;; Visual
    (when (urdf-link-visuals link)
      (dolist (visual (urdf-link-visuals link))
        (format s "~A" (generate-visual visual precision))))

    ;; Collision
    (when (urdf-link-collisions link)
      (dolist (collision (urdf-link-collisions link))
        (format s "~A" (generate-collision collision precision))))

    (format s "</link>")))

(defun generate-joint (joint &optional (precision 8))
  "Generate XML for a joint element."
  (with-output-to-string (s)
    (format s "<joint name=\"~A\" type=\"~A\">~%"
            (xml-escape (urdf-joint-name joint))
            (string-downcase (symbol-name (urdf-joint-type joint))))

    ;; Parent
    (format s "  <parent link=\"~A\"/>~%"
            (xml-escape (urdf-joint-parent-link joint)))

    ;; Child
    (format s "  <child link=\"~A\"/>~%"
            (xml-escape (urdf-joint-child-link joint)))

    ;; Origin
    (let ((origin (urdf-joint-origin joint)))
      (let ((rpy (rotation-to-rpy (transform-rotation origin))))
        (format s "  <origin xyz=\"~A ~A ~A\" rpy=\"~A ~A ~A\"/>~%"
                (format-double (aref (transform-translation origin) 0) precision)
                (format-double (aref (transform-translation origin) 1) precision)
                (format-double (aref (transform-translation origin) 2) precision)
                (format-double (aref rpy 0) precision)
                (format-double (aref rpy 1) precision)
                (format-double (aref rpy 2) precision))))

    ;; Axis (for revolute, prismatic, continuous)
    (when (member (urdf-joint-type joint) '(:revolute :prismatic :continuous))
      (let ((axis (urdf-joint-axis joint)))
        (format s "  <axis xyz=\"~A ~A ~A\"/>~%"
                (format-double (aref axis 0) precision)
                (format-double (aref axis 1) precision)
                (format-double (aref axis 2) precision))))

    ;; Limits
    (when (urdf-joint-limits joint)
      (let ((limits (urdf-joint-limits joint)))
        (format s "  <limit lower=\"~A\" upper=\"~A\" effort=\"~A\" velocity=\"~A\"/>~%"
                (format-double (joint-limits-lower limits) precision)
                (format-double (joint-limits-upper limits) precision)
                (format-double (joint-limits-effort limits) precision)
                (format-double (joint-limits-velocity limits) precision))))

    ;; Dynamics
    (when (urdf-joint-dynamics joint)
      (let ((dyn (urdf-joint-dynamics joint)))
        (format s "  <dynamics damping=\"~A\" friction=\"~A\"/>~%"
                (format-double (joint-dynamics-damping dyn) precision)
                (format-double (joint-dynamics-friction dyn) precision))))

    (format s "</joint>")))

(defun generate-visual (visual &optional (precision 8))
  "Generate XML for a visual element."
  (with-output-to-string (s)
    (format s "  <visual>~%")

    ;; Origin
    (let ((origin (visual-geometry-origin visual)))
      (let ((rpy (rotation-to-rpy (transform-rotation origin))))
        (format s "    <origin xyz=\"~A ~A ~A\" rpy=\"~A ~A ~A\"/>~%"
                (format-double (aref (transform-translation origin) 0) precision)
                (format-double (aref (transform-translation origin) 1) precision)
                (format-double (aref (transform-translation origin) 2) precision)
                (format-double (aref rpy 0) precision)
                (format-double (aref rpy 1) precision)
                (format-double (aref rpy 2) precision))))

    ;; Geometry
    (cond
      ((visual-geometry-mesh visual)
       (format s "~A" (generate-mesh-geometry (visual-geometry-mesh visual))))
      ((visual-geometry-primitive visual)
       (format s "~A" (generate-primitive-geometry (visual-geometry-primitive visual)))))

    ;; Material
    (when (visual-geometry-material visual)
      (format s "~A" (generate-material-inline (visual-geometry-material visual))))

    (format s "  </visual>~%")))

(defun generate-collision (collision &optional (precision 8))
  "Generate XML for a collision element."
  (with-output-to-string (s)
    (format s "  <collision>~%")

    ;; Origin
    (let ((origin (collision-geometry-origin collision)))
      (let ((rpy (rotation-to-rpy (transform-rotation origin))))
        (format s "    <origin xyz=\"~A ~A ~A\" rpy=\"~A ~A ~A\"/>~%"
                (format-double (aref (transform-translation origin) 0) precision)
                (format-double (aref (transform-translation origin) 1) precision)
                (format-double (aref (transform-translation origin) 2) precision)
                (format-double (aref rpy 0) precision)
                (format-double (aref rpy 1) precision)
                (format-double (aref rpy 2) precision))))

    ;; Geometry
    (when (collision-geometry-primitive collision)
      (format s "~A" (generate-primitive-geometry (collision-geometry-primitive collision))))

    (format s "  </collision>~%")))

(defun generate-mesh-geometry (mesh)
  "Generate XML for a mesh geometry."
  (with-output-to-string (s)
    (format s "    <geometry>~%")
    (format s "      <mesh filename=\"~A\" scale=\"~A ~A ~A\"/>~%"
            (xml-escape (mesh-geometry-filename mesh))
            (format-double (aref (mesh-geometry-scale mesh) 0))
            (format-double (aref (mesh-geometry-scale mesh) 1))
            (format-double (aref (mesh-geometry-scale mesh) 2)))
    (format s "    </geometry>~%")))

(defun generate-primitive-geometry (prim)
  "Generate XML for a primitive geometry."
  (with-output-to-string (s)
    (format s "    <geometry>~%")
    (case (primitive-geometry-type prim)
      (:box
       (format s "      <box size=\"~A ~A ~A\"/>~%"
               (format-double (aref (primitive-geometry-size prim) 0))
               (format-double (aref (primitive-geometry-size prim) 1))
               (format-double (aref (primitive-geometry-size prim) 2))))
      (:cylinder
       (format s "      <cylinder radius=\"~A\" length=\"~A\"/>~%"
               (format-double (primitive-geometry-radius prim))
               (format-double (primitive-geometry-length prim))))
      (:sphere
       (format s "      <sphere radius=\"~A\"/>~%"
               (format-double (primitive-geometry-radius prim)))))
    (format s "    </geometry>~%")))

(defun generate-material (material)
  "Generate XML for a material element."
  (with-output-to-string (s)
    (format s "<material name=\"~A\">~%" (xml-escape (material-name material)))
    (format s "  <color rgba=\"~A ~A ~A ~A\"/>~%"
            (format-double (aref (material-color material) 0))
            (format-double (aref (material-color material) 1))
            (format-double (aref (material-color material) 2))
            (format-double (aref (material-color material) 3)))
    (format s "</material>")))

(defun generate-material-inline (material)
  "Generate inline XML for a material reference."
  (with-output-to-string (s)
    (format s "    <material name=\"~A\"/>~%"
            (xml-escape (material-name material)))))

(defun generate-sensor (sensor &optional (precision 8))
  "Generate XML for a sensor element (iDynTree format)."
  (with-output-to-string (s)
    (format s "<sensor name=\"~A\" type=\"~A\">~%"
            (xml-escape (sensor-info-sensor-name sensor))
            (sensor-type-to-string (sensor-info-type sensor)))
    (format s "  <parent link=\"~A\"/>~%"
            (xml-escape (sensor-info-link-name sensor)))
    (let ((origin (sensor-info-transform sensor)))
      (format s "  <origin xyz=\"~A ~A ~A\" rpy=\"~A ~A ~A\"/>~%"
              (format-double (aref (transform-translation origin) 0) precision)
              (format-double (aref (transform-translation origin) 1) precision)
              (format-double (aref (transform-translation origin) 2) precision)
              (let ((rpy (rotation-to-rpy (transform-rotation origin))))
                (format nil "~A ~A ~A"
                        (format-double (aref rpy 0) precision)
                        (format-double (aref rpy 1) precision)
                        (format-double (aref rpy 2) precision)))))
    (format s "</sensor>")))

(defun generate-ft-sensor-gazebo (ft-sensor joint-name &optional (precision 8))
  "Generate Gazebo FT sensor plugin XML."
  (with-output-to-string (s)
    (format s "<gazebo reference=\"~A\">~%" (xml-escape joint-name))
    (format s "  <sensor name=\"~A\" type=\"force_torque\">~%"
            (xml-escape (ft-sensor-info-sensor-name ft-sensor)))
    (format s "    <force_torque>~%")
    (format s "      <frame>~A</frame>~%" (ft-sensor-info-frame ft-sensor))
    (format s "      <direction>child_to_parent</format>~%")
    (format s "    </force_torque>~%")
    (format s "  </sensor>~%")
    (format s "</gazebo>")))

;;; ============================================================================
;;; Model building functions
;;; ============================================================================

(defun create-urdf-model (&key name)
  "Create a new URDF model structure."
  (make-urdf-model :name (or name "robot")))

(defun add-link-to-model (model link)
  "Add a link to the URDF model."
  (setf (gethash (urdf-link-name link) (urdf-model-links model)) link))

(defun add-joint-to-model (model joint)
  "Add a joint to the URDF model."
  (setf (gethash (urdf-joint-name joint) (urdf-model-joints model)) joint))

(defun add-material-to-model (model material)
  "Add a material to the URDF model."
  (setf (gethash (material-name material) (urdf-model-materials model)) material))

(defun add-sensor-to-model (model sensor)
  "Add a sensor to the URDF model."
  (push sensor (urdf-model-sensors model)))

(defun add-xml-blob-to-model (model blob)
  "Add a custom XML blob to the URDF model."
  (push blob (urdf-model-xml-blobs model)))

;;; ============================================================================
;;; File output
;;; ============================================================================

(defun write-urdf-to-file (model file-path &key (precision 8))
  "Write URDF model to a file."
  (ensure-directories-exist file-path)
  (with-open-file (stream file-path :direction :output
                                   :if-exists :supersede
                                   :if-does-not-exist :create)
    (format stream "~A" (generate-urdf model :precision precision)))
  (print-to-message-window (format nil "URDF written to ~A" file-path)))
