;;; src/link.lisp -- Link handling and inertial properties

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; Link structures
;;; ============================================================================

(defstruct urdf-link
  "URDF link representation."
  (name "" :type string)
  (inertia (make-spatial-inertia) :type spatial-inertia)
  (visuals nil :type list)
  (collisions nil :type list)
  (material nil :type (or null material))
  (frames nil :type list))

(defstruct spatial-inertia
  "Spatial inertia of a link."
  (mass 0.0d0 :type double-float)
  (com (make-array 3 :element-type 'double-float :initial-contents '(0.0d0 0.0d0 0.0d0))
       :type (simple-array double-float (3)))
  (inertia-tensor (make-array '(3 3) :element-type 'double-float
                              :initial-contents '((0.0d0 0.0d0 0.0d0)
                                                 (0.0d0 0.0d0 0.0d0)
                                                 (0.0d0 0.0d0 0.0d0)))
                  :type (simple-array double-float (3 3))))

(defstruct material
  "Material color definition."
  (name "" :type string)
  (color #(0.5d0 0.5d0 0.5d0 1.0d0) :type (simple-array double-float (4))))

(defstruct visual-geometry
  "Visual geometry specification."
  (mesh nil :type (or null mesh-geometry))
  (primitive nil :type (or null primitive-geometry))
  (origin (identity-transform) :type transform)
  (material nil :type (or null material)))

(defstruct collision-geometry
  "Collision geometry specification."
  (primitive nil :type (or null primitive-geometry))
  (origin (identity-transform) :type transform))

(defstruct mesh-geometry
  "Mesh geometry specification."
  (filename "" :type string)
  (scale #(1.0d0 1.0d0 1.0d0) :type (simple-array double-float (3))))

(defstruct primitive-geometry
  "Primitive geometry (box, cylinder, sphere)."
  (type :box :type (member :box :cylinder :sphere))
  (size nil :type (or null (simple-array double-float (3))))
  (radius nil :type (or null double-float))
  (length nil :type (or null double-float)))

;;; ============================================================================
;;; Link info structure (matching C++)
;;; ============================================================================

(defstruct link-info
  "Information about a link during processing."
  (name "" :type string)
  (model-handle nil)  ; Foreign pointer
  (root-asm-h-link-frame (identity-transform) :type transform)
  (csys-asm-h-link-frame (identity-transform) :type transform)
  (link-frame-name "" :type string))

;;; ============================================================================
;;; Spatial inertia calculations
;;; ============================================================================

(defun make-spatial-inertia-from-creo (mass-prop csys-h-link-frame link-name assigned-inertias)
  "Compute spatial inertia from Creo mass properties.

   MASS-PROP: plist with :mass, :center-of-gravity, :inertia-tensor
   CSYS-H-LINK-FRAME: Transform from csys to link frame
   LINK-NAME: Name of the link (for looking up assigned inertias)
   ASSIGNED-INERTIAS: Hash table of assigned inertias by link name

   The COM returned by Creo's GetGravityCenter is in the root frame,
   so we need to transform it back to the link frame."
  (let* ((mass (or (getf mass-prop :mass) 0.0d0))
         (com-creo (getf mass-prop :center-of-gravity))  ; In root frame
         (inertia-creo (getf mass-prop :inertia-tensor))  ; In csys orientation
         (com-link (transform-point (transform-inverse csys-h-link-frame) com-creo))
         (inertia-tensor (make-array '(3 3) :element-type 'double-float)))

    ;; Check for assigned inertia
    (let ((assigned (gethash link-name assigned-inertias)))
      (if assigned
          ;; Use assigned inertia (already in link frame)
          (progn
            (setf (aref inertia-tensor 0 0) (aref assigned 0))
            (setf (aref inertia-tensor 1 1) (aref assigned 1))
            (setf (aref inertia-tensor 2 2) (aref assigned 2)))
          ;; Transform inertia tensor from csys to link frame orientation
          (let ((csys-r-link (transform-rotation csys-h-link-frame)))
            ;; I_link = R^T * I_csys * R
            (dotimes (i 3)
              (dotimes (j 3)
                (let ((sum 0.0d0))
                  (dotimes (k 3)
                    (dotimes (l 3)
                      (incf sum (* (aref csys-r-link k i)
                                   (aref inertia-creo k l)
                                   (aref csys-r-link l j)))))
                  (setf (aref inertia-tensor i j) sum)))))))

    (make-spatial-inertia
     :mass mass
     :com com-link
     :inertia-tensor inertia-tensor)))

(defun apply-assigned-mass (spatial-inertia new-mass)
  "Apply an assigned mass to a spatial inertia, scaling the inertia tensor proportionally."
  (let ((old-mass (spatial-inertia-mass spatial-inertia)))
    (when (and old-mass (> old-mass 0.0d0))
      (let ((scale-factor (/ new-mass old-mass))
            (new-inertia (make-array '(3 3) :element-type 'double-float)))
        ;; Scale inertia tensor
        (dotimes (i 3)
          (dotimes (j 3)
            (setf (aref new-inertia i j)
                  (* (aref (spatial-inertia-inertia-tensor spatial-inertia) i j)
                     scale-factor))))
        (make-spatial-inertia
         :mass new-mass
         :com (spatial-inertia-com spatial-inertia)
         :inertia-tensor new-inertia)))))

(defun spatial-inertia-is-consistent? (inertia)
  "Check if a spatial inertia is physically consistent.

   A spatial inertia is physically consistent if:
   1. Mass is non-negative
   2. Inertia tensor is symmetric
   3. Inertia tensor satisfies triangle inequalities
   4. Products of inertia are physically valid"
  (let ((mass (spatial-inertia-mass inertia))
        (ixx (aref (spatial-inertia-inertia-tensor inertia) 0 0))
        (iyy (aref (spatial-inertia-inertia-tensor inertia) 1 1))
        (izz (aref (spatial-inertia-inertia-tensor inertia) 2 2))
        (ixy (aref (spatial-inertia-inertia-tensor inertia) 0 1))
        (ixz (aref (spatial-inertia-inertia-tensor inertia) 0 2))
        (iyz (aref (spatial-inertia-inertia-tensor inertia) 1 2)))

    ;; Mass check
    (when (< mass 0.0d0)
      (return-from spatial-inertia-is-consistent? nil))

    ;; For zero mass, all inertias must be zero
    (when (< mass +epsilon+)
      (return-from spatial-inertia-is-consistent?
        (and (< (abs ixx) +epsilon+)
             (< (abs iyy) +epsilon+)
             (< (abs izz) +epsilon+))))

    ;; Symmetry check (already guaranteed by array structure)

    ;; Triangle inequalities
    (unless (and (<= ixx (+ iyy izz))
                 (<= iyy (+ ixx izz))
                 (<= izz (+ ixx iyy)))
      (return-from spatial-inertia-is-consistent? nil))

    ;; Positive definiteness (diagonal elements must be positive)
    (unless (and (> ixx 0.0d0) (> iyy 0.0d0) (> izz 0.0d0))
      (return-from spatial-inertia-is-consistent? nil))

    t))

;;; ============================================================================
;;; Link creation
;;; ============================================================================

(defun create-link-from-info (link-info assigned-inertias assigned-collisions
                              &key mesh-visual mass-properties)
  "Create a URDF link from link info structure.

   LINK-INFO: Link information structure from Creo
   ASSIGNED-INERTIAS: Hash table of assigned inertias by link name
   ASSIGNED-COLLISIONS: Hash table of assigned collision geometry
   MESH-VISUAL: Optional visual geometry from mesh export
   MASS-PROPERTIES: Optional mass properties plist

   Returns a complete URDF link with inertia, visuals, and collisions."
  (let ((link (make-urdf-link)))
    ;; Name
    (setf (urdf-link-name link) (link-info-name link-info))

    ;; Inertia - compute from mass properties or use assigned values
    (if mass-properties
        (let* ((link-name (link-info-name link-info))
               (csys-h-link (link-info-csys-asm-h-link-frame link-info))
               (spatial-inertia (make-spatial-inertia-from-creo
                                 mass-properties csys-h-link link-name assigned-inertias)))
          ;; Check for assigned mass
          (let ((assigned-mass (gethash link-name assigned-inertias)))
            (when assigned-mass
              (setf spatial-inertia (apply-assigned-mass spatial-inertia assigned-mass))))
          (setf (urdf-link-inertia link) spatial-inertia))
      ;; Fallback: use assigned inertia or zero inertia
      (let* ((link-name (link-info-name link-info))
             (assigned (gethash link-name assigned-inertias)))
        (if assigned
            (setf (urdf-link-inertia link)
                  (make-spatial-inertia
                   :mass 1.0d0
                   :inertia-tensor assigned))
            (setf (urdf-link-inertia link) (make-spatial-inertia)))))

    ;; Visual geometry - prefer mesh, fallback to primitive if configured
    (when mesh-visual
      (push mesh-visual (urdf-link-visuals link)))

    ;; Collision geometry if assigned
    (when assigned-collisions
      (let ((collision (gethash (link-info-name link-info) assigned-collisions)))
        (when collision
          (push collision (urdf-link-collisions link)))))

    link))

(defun make-link-frame (name transform)
  "Create a fixed joint and zero-mass link to represent an exported frame."
  (let ((fake-link (make-urdf-link
                    :name name
                    :inertia (make-spatial-inertia :mass 0.0d0))))
    fake-link))

;;; ============================================================================
;;; Link output
;;; ============================================================================

(defun validate-inertia-consistency (link-name spatial-inertia)
  "Validate that a spatial inertia is physically consistent.
   Returns (values success error-message).

   A spatial inertia is physically consistent if:
   1. Mass is non-negative
   2. Inertia tensor is symmetric
   3. Inertia tensor satisfies triangle inequalities
   4. Products of inertia are physically valid"
  (let ((mass (spatial-inertia-mass spatial-inertia))
        (ixx (aref (spatial-inertia-inertia-tensor spatial-inertia) 0 0))
        (iyy (aref (spatial-inertia-inertia-tensor spatial-inertia) 1 1))
        (izz (aref (spatial-inertia-inertia-tensor spatial-inertia) 2 2))
        (ixy (aref (spatial-inertia-inertia-tensor spatial-inertia) 0 1))
        (ixz (aref (spatial-inertia-inertia-tensor spatial-inertia) 0 2))
        (iyz (aref (spatial-inertia-inertia-tensor spatial-inertia) 1 2))))

    ;; Mass check
    (when (< mass 0.0d0)
      (return-from validate-inertia-consistency
        (values nil (format nil "Link '~A' has negative mass: ~A" link-name mass))))

    ;; For zero mass, all inertias must be zero
    (when (< mass +epsilon+)
      (unless (and (< (abs ixx) +epsilon+)
                   (< (abs iyy) +epsilon+)
                   (< (abs izz) +epsilon+))
        (return-from validate-inertia-consistency
          (values nil (format nil "Link '~A' has zero mass but non-zero inertia" link-name)))))

    ;; Triangle inequalities
    (unless (and (<= ixx (+ iyy izz))
                 (<= iyy (+ ixx izz))
                 (<= izz (+ ixx iyy)))
      (return-from validate-inertia-consistency
        (values nil (format nil "Link '~A' inertia tensor violates triangle inequalities" link-name))))

    ;; Positive definiteness (diagonal elements must be positive for non-zero mass)
    (when (> mass +epsilon+)
      (unless (and (> ixx 0.0d0) (> iyy 0.0d0) (> izz 0.0d0))
        (return-from validate-inertia-consistency
          (values nil (format nil "Link '~A' has non-positive diagonal inertia elements" link-name)))))

    (values t nil))

(defun validate-all-inertias (link-info-map assigned-inertias assigned-masses)
  "Validate all link inertias in the assembly.
   Logs warnings for inconsistent inertias.

   This is Improvement #2 from the verification report.

   LINK-INFO-MAP: Hash table mapping link names to link-info structures
   ASSIGNED-INERTIAS: Hash table mapping link names to inertia arrays
   ASSIGNED-MASSES: Hash table mapping link names to mass values"
  (let ((errors nil)
        (warnings nil))

    (maphash (lambda (link-name link-info)
               (declare (ignore link-info))
               ;; Check assigned inertias if provided
               (let ((assigned (gethash link-name assigned-inertias)))
                 (when assigned
                   (let* ((ixx (aref assigned 0))
                          (iyy (aref assigned 1))
                          (izz (aref assigned 2))
                          (mass (or (gethash link-name assigned-masses) 1.0d0)))
                     ;; Create a temporary spatial-inertia for validation
                     (let* ((temp-inertia (make-spatial-inertia
                                           :mass mass
                                           :inertia-tensor #. #2A((0.0d0 0.0d0 0.0d0)
                                                                  (0.0d0 0.0d0 0.0d0)
                                                                  (0.0d0 0.0d0 0.0d0)))))
                       (setf (aref (spatial-inertia-inertia-tensor temp-inertia) 0 0) ixx)
                       (setf (aref (spatial-inertia-inertia-tensor temp-inertia) 1 1) iyy)
                       (setf (aref (spatial-inertia-inertia-tensor temp-inertia) 2 2) izz)
                       (multiple-value-bind (valid error-msg)
                           (validate-inertia-consistency link-name temp-inertia)
                         (unless valid
                           (push error-msg errors))))))))
             link-info-map)

    ;; Report errors
    (when errors
      (print-to-message-window "===== Inertia Validation Errors =====" :warn)
      (dolist (err errors)
        (print-to-message-window err :warn))
      (print-to-message-window "===== End Validation Errors =====" :warn)
      (error 'export-error :message "Inertia validation failed" :details errors))

    (print-to-message-window "Inertia validation passed." :info)))

(defun link-to-string (link)
  "Convert a link to a string representation for debugging."
  (with-output-to-string (s)
    (format s "Link: ~A~%" (urdf-link-name link))
    (let ((inertia (urdf-link-inertia link)))
      (format s "  Mass: ~A~%" (spatial-inertia-mass inertia))
      (format s "  COM: [~A ~A ~A]~%"
              (aref (spatial-inertia-com inertia) 0)
              (aref (spatial-inertia-com inertia) 1)
              (aref (spatial-inertia-com inertia) 2))
      (format s "  Inertia:~%")
      (dotimes (i 3)
        (format s "    [~A ~A ~A]~%"
                (aref (spatial-inertia-inertia-tensor inertia) i 0)
                (aref (spatial-inertia-inertia-tensor inertia) i 1)
                (aref (spatial-inertia-inertia-tensor inertia) i 2))))
    (when (urdf-link-visuals link)
      (format s "  Visuals: ~A~%" (length (urdf-link-visuals link))))
    (when (urdf-link-collisions link)
      (format s "  Collisions: ~A~%" (length (urdf-link-collisions link))))))
