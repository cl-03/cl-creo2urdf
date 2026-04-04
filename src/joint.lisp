;;; src/joint.lisp -- Joint handling and URDF joint creation

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; Joint structures
;;; ============================================================================

(defstruct urdf-joint
  "URDF joint representation."
  (name "" :type string)
  (type :unknown :type (member :unknown :revolute :continuous :prismatic
                               :fixed :floating :planar :spherical))
  (parent-link "" :type string)
  (child-link "" :type string)
  (origin (identity-transform) :type transform)
  (axis (vector 1.0d0 0.0d0 0.0d0) :type (simple-array double-float (3)))
  (limits nil :type (or null joint-limits))
  (dynamics nil :type (or null joint-dynamics))
  (safety-controller nil :type (or null safety-controller)))

(defstruct joint-limits
  "Joint limit specifications."
  (lower 0.0d0 :type double-float)
  (upper 0.0d0 :type double-float)
  (effort 0.0d0 :type double-float)
  (velocity 0.0d0 :type double-float))

(defstruct joint-dynamics
  "Joint dynamics parameters."
  (damping 0.0d0 :type double-float)
  (friction 0.0d0 :type double-float))

(defstruct safety-controller
  "Safety controller parameters."
  (k-position 0.0d0 :type double-float)
  (k-velocity 0.0d0 :type double-float)
  (soft-lower-limit 0.0d0 :type double-float)
  (soft-upper-limit 0.0d0 :type double-float))

;;; ============================================================================
;;; Joint type conversion
;;; ============================================================================

(defun joint-type-to-urdf (joint-type)
  "Convert internal joint type to URDF joint type."
  (case joint-type
    (:revolute :revolute)
    (:prismatic :prismatic)
    (:fixed :fixed)
    (:spherical :spherical)  ; Will be expanded to 3 revolute joints
    (otherwise :unknown)))

(defun creotype-to-joint-type (creo-constraint-type)
  "Convert Creo constraint type to internal joint type.

   Creo constraint types (from ProAsmcompSetType):
   - 21 (Pin)      -> Revolute joint
   - 12 (Slider)   -> Prismatic joint
   - 14 (Ball)     -> Spherical joint (expanded to 3 revolute joints)
   - 13 (Cylinder) -> Continuous joint (rotation + translation)
   - 5 (Fixed)     -> Fixed joint
   - 16 (Weld)     -> Fixed joint"
  (case creo-constraint-type
    (+creo-constraint-pin+ :revolute)        ; PRO_ASM_SET_TYPE_PIN
    (+creo-constraint-slider+ :prismatic)    ; PRO_ASM_SET_TYPE_SLIDER
    (+creo-constraint-ball+ :spherical)      ; PRO_ASM_SET_TYPE_BALL
    (+creo-constraint-cylinder+ :continuous) ; PRO_ASM_SET_TYPE_CYLINDER
    (+creo-constraint-fixed+ :fixed)         ; PRO_ASM_SET_TYPE_FIXED
    (+creo-constraint-weld+ :fixed)          ; PRO_ASM_SET_TYPE_WELD
    (otherwise :fixed)))

;;; ============================================================================
;;; Joint creation from ElementTree
;;; ============================================================================

(defun create-joint-from-info (joint-info parent-link child-link)
  "Create a URDF joint from joint info structure."
  (let ((joint (make-urdf-joint)))
    ;; Joint type
    (setf (urdf-joint-type joint) (joint-type-to-urdf (joint-info-type joint-info)))

    ;; Links
    (setf (urdf-joint-parent-link joint) parent-link)
    (setf (urdf-joint-child-link joint) child-link)

    ;; Limits from joint info
    (when (joint-info-limits joint-info)
      (let ((limits (make-joint-limits)))
        (setf (joint-limits-lower limits)
              (* (car (joint-info-limits joint-info)) +deg2rad+))  ; Convert to radians
        (setf (joint-limits-upper limits)
              (* (cdr (joint-info-limits joint-info)) +deg2rad+))
        (setf (urdf-joint-limits joint) limits)))

    ;; Dynamics
    (when (joint-info-dynamics joint-info)
      (let ((dynamics (make-joint-dynamics)))
        (setf (joint-dynamics-damping dynamics)
              (car (joint-info-dynamics joint-info)))
        (setf (joint-dynamics-friction dynamics)
              (cdr (joint-info-dynamics joint-info)))
        (setf (urdf-joint-dynamics joint) dynamics)))

    joint))

(defun set-joint-axis (joint axis)
  "Set the joint axis direction."
  (setf (urdf-joint-axis joint) (normalize-vector axis)))

(defun set-joint-origin (joint transform)
  "Set the joint origin transform."
  (setf (urdf-joint-origin joint) transform))

;;; ============================================================================
;;; Spherical joint handling
;;; ============================================================================

(defun expand-spherical-joint (joint parent-link child-link joint-name)
  "Expand a spherical joint into three revolute joints with zero-mass intermediate links.

   In URDF, spherical joints are not natively supported. We represent them as
   a chain of three revolute joints with orthogonal axes intersecting at one point,
   with two middle links having zero mass.

   Returns a list of joint-link pairs."
  (let ((joints nil)
        (links nil)
        (origin (urdf-joint-origin joint))
        (pos (transform-translation origin)))

    ;; Create intermediate link names
    (let* ((base-name (or joint-name "spherical_joint"))
           (link1-name (format nil "~A_intermediate_1" base-name))
           (link2-name (format nil "~A_intermediate_2" base-name))

           ;; Joint 1: Rotation around X axis
           (joint1 (make-urdf-joint
                    :name (format nil "~A_x" base-name)
                    :type :revolute
                    :parent-link parent-link
                    :child-link link1-name
                    :origin origin
                    :axis #(1.0d0 0.0d0 0.0d0)
                    :limits (make-joint-limits :lower (- pi) :upper pi
                                               :effort 1000.0d0 :velocity 10.0d0)))

           ;; Joint 2: Rotation around Y axis
           (joint2 (make-urdf-joint
                    :name (format nil "~A_y" base-name)
                    :type :revolute
                    :parent-link link1-name
                    :child-link link2-name
                    :origin (identity-transform)
                    :axis #(0.0d0 1.0d0 0.0d0)
                    :limits (make-joint-limits :lower (- pi) :upper pi
                                               :effort 1000.0d0 :velocity 10.0d0)))

           ;; Joint 3: Rotation around Z axis
           (joint3 (make-urdf-joint
                    :name (format nil "~A_z" base-name)
                    :type :revolute
                    :parent-link link2-name
                    :child-link child-link
                    :origin (identity-transform)
                    :axis #(0.0d0 0.0d0 1.0d0)
                    :limits (make-joint-limits :lower (- pi) :upper pi
                                               :effort 1000.0d0 :velocity 10.0d0)))

           ;; Zero mass intermediate links
           (link1 (make-urdf-link
                   :name link1-name
                   :inertia (make-spatial-inertia :mass 0.0d0
                                                  :com #(0.0d0 0.0d0 0.0d0)
                                                  :inertia-tensor #2A((0.0d0 0.0d0 0.0d0)
                                                                      (0.0d0 0.0d0 0.0d0)
                                                                      (0.0d0 0.0d0 0.0d0)))))
           (link2 (make-urdf-link
                   :name link2-name
                   :inertia (make-spatial-inertia :mass 0.0d0
                                                  :com #(0.0d0 0.0d0 0.0d0)
                                                  :inertia-tensor #2A((0.0d0 0.0d0 0.0d0)
                                                                      (0.0d0 0.0d0 0.0d0)
                                                                      (0.0d0 0.0d0 0.0d0))))))

      ;; Add to lists
      (push joint1 joints)
      (push joint2 joints)
      (push joint3 joints)
      (push link1 links)
      (push link2 links)

      (values joints links))))

;;; ============================================================================
;;; Joint limits from CSV
;;; ============================================================================

(defun read-joint-limits-from-csv (csv-data joint-name)
  "Read joint limits from CSV data.
   CSV-DATA is a hash table mapping joint names to their parameters.
   Returns a joint-limits structure or NIL if not found."
  (let ((row (gethash joint-name csv-data)))
    (unless row
      (return-from read-joint-limits-from-csv nil))

    (let ((limits (make-joint-limits)))
      ;; Convert degrees to radians for position limits
      (when (getf row :lower-limit)
        (setf (joint-limits-lower limits)
              (* (getf row :lower-limit) +deg2rad+)))
      (when (getf row :upper-limit)
        (setf (joint-limits-upper limits)
              (* (getf row :upper-limit) +deg2rad+)))

      ;; These are already in correct units
      (setf (joint-limits-velocity limits) (or (getf row :velocity-limit) 0.0d0))
      (setf (joint-limits-effort limits) (or (getf row :effort-limit) 0.0d0))
      (setf (joint-dynamics-damping limits) (or (getf row :damping) 0.0d0))
      (setf (joint-dynamics-friction limits) (or (getf row :friction) 0.0d0))

      limits)))

;;; ============================================================================
;;; Joint validation
;;; ============================================================================

(defun validate-joint (joint)
  "Validate a URDF joint for correctness.
   Returns (values success error-message)."
  (cond
    ((string= (urdf-joint-name joint) "")
     (values nil "Joint name is empty"))

    ((string= (urdf-joint-parent-link joint) "")
     (values nil "Parent link is empty"))

    ((string= (urdf-joint-child-link joint) "")
     (values nil "Child link is empty"))

    ((eq (urdf-joint-type joint) :unknown)
     (values nil "Unknown joint type"))

    ((and (member (urdf-joint-type joint) '(:revolute :prismatic :continuous))
          (null (urdf-joint-axis joint)))
     (values nil "Joint type requires axis but axis is not set"))

    ((and (eq (urdf-joint-type joint) :revolute)
          (or (null (joint-limits-lower (urdf-joint-limits joint)))
              (null (joint-limits-upper (urdf-joint-limits joint)))))
     (values nil "Revolute joint should have limits"))

    (t (values t nil))))

;;; ============================================================================
;;; Joint output
;;; ============================================================================

(defun joint-to-string (joint)
  "Convert a joint to a string representation for debugging."
  (with-output-to-string (s)
    (format s "Joint: ~A~%" (urdf-joint-name joint))
    (format s "  Type: ~A~%" (urdf-joint-type joint))
    (format s "  Parent: ~A~%" (urdf-joint-parent-link joint))
    (format s "  Child: ~A~%" (urdf-joint-child-link joint))
    (format s "  Axis: [~A ~A ~A]~%"
            (aref (urdf-joint-axis joint) 0)
            (aref (urdf-joint-axis joint) 1)
            (aref (urdf-joint-axis joint) 2))
    (when (urdf-joint-limits joint)
      (format s "  Limits: lower=~A upper=~A~%"
              (joint-limits-lower (urdf-joint-limits joint))
              (joint-limits-upper (urdf-joint-limits joint))))
    (when (urdf-joint-dynamics joint)
      (format s "  Dynamics: damping=~A friction=~A~%"
              (joint-dynamics-damping (urdf-joint-dynamics joint))
              (joint-dynamics-friction (urdf-joint-dynamics joint))))))
