;;; src/transform.lisp -- Coordinate transformations and matrix operations

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; Transform structure
;;; ============================================================================

(defstruct (transform (:constructor make-transform*)
                      (:copier nil))  ; Disable auto-generated copy-transform
  "4x4 homogeneous transformation matrix.
   Represents a rigid body transformation with rotation (3x3) and translation (3x1)."
  (rotation (make-array '(3 3) :initial-element 0.0d0 :element-type 'double-float))
  (translation (make-array 3 :initial-element 0.0d0 :element-type 'double-float)))

(defun make-transform (&optional (rotation nil) (translation nil))
  "Create a new transform with optional rotation and translation."
  (make-transform*
   :rotation (if rotation
                 (copy-array rotation)
                 (make-array '(3 3) :initial-element 0.0d0 :element-type 'double-float))
   :translation (if translation
                    (copy-array translation)
                    (make-array 3 :initial-element 0.0d0 :element-type 'double-float))))

(defun identity-transform ()
  "Create an identity transformation."
  (let ((tf (make-transform)))
    ;; Set rotation to identity
    (setf (aref (transform-rotation tf) 0 0) 1.0d0)
    (setf (aref (transform-rotation tf) 1 1) 1.0d0)
    (setf (aref (transform-rotation tf) 2 2) 1.0d0)
    tf))

(defun copy-transform (tf)
  "Create a deep copy of a transform."
  (let ((new-tf (make-transform)))
    (setf (transform-rotation new-tf)
          (map 'array #'identity (transform-rotation tf)))
    (setf (transform-translation new-tf)
          (map 'vector #'identity (transform-translation tf)))
    new-tf))

;;; ============================================================================
;;; Transform accessors
;;; ============================================================================

(defun transform-rotation-row (tf row)
  "Get a row from the rotation matrix."
  (let ((rot (transform-rotation tf)))
    (vector (aref rot row 0) (aref rot row 1) (aref rot row 2))))

(defun transform-rotation-col (tf col)
  "Get a column from the rotation matrix."
  (let ((rot (transform-rotation tf)))
    (vector (aref rot 0 col) (aref rot 1 col) (aref rot 2 col))))

(defun (setf transform-rotation-row) (new-value tf row)
  "Set a row in the rotation matrix."
  (let ((rot (transform-rotation tf)))
    (setf (aref rot row 0) (aref new-value 0))
    (setf (aref rot row 1) (aref new-value 1))
    (setf (aref rot row 2) (aref new-value 2))))

;;; ============================================================================
;;; Transform from Creo data structures
;;; ============================================================================

(defun transform-from-creo (creo-transform &optional (scale #(1.0d0 1.0d0 1.0d0)))
  "Convert a Creo pfcTransform3D to a Lisp transform structure.

   CREO-TRANSFORM is expected to be a foreign pointer or a plist with:
   - :origin - array of 3 doubles
   - :matrix - 3x3 array of doubles

   SCALE is applied to the translation component."
  (if (null creo-transform)
      (identity-transform)
      (let ((tf (make-transform)))
        ;; Extract origin (translation)
        (let ((origin (creo-transform-origin creo-transform)))
          (when origin
            (setf (aref (transform-translation tf) 0)
                  (* (aref origin 0) (aref scale 0)))
            (setf (aref (transform-translation tf) 1)
                  (* (aref origin 1) (aref scale 1)))
            (setf (aref (transform-translation tf) 2)
                  (* (aref origin 2) (aref scale 2)))))

        ;; Extract rotation matrix
        (let ((matrix (creo-transform-matrix creo-transform)))
          (when matrix
            (dotimes (i 3)
              (dotimes (j 3)
                (setf (aref (transform-rotation tf) i j)
                      (aref matrix i j))))))

        tf)))

(defun transform-from-creo-components (origin matrix &optional (scale #(1.0d0 1.0d0 1.0d0)))
  "Create a transform from Creo origin and matrix components."
  (let ((tf (make-transform)))
    ;; Set translation with scale
    (setf (aref (transform-translation tf) 0) (* (aref origin 0) (aref scale 0)))
    (setf (aref (transform-translation tf) 1) (* (aref origin 1) (aref scale 1)))
    (setf (aref (transform-translation tf) 2) (* (aref origin 2) (aref scale 2)))

    ;; Set rotation
    (dotimes (i 3)
      (dotimes (j 3)
        (setf (aref (transform-rotation tf) i j) (aref matrix i j))))

    tf))

;;; ============================================================================
;;; Transform operations
;;; ============================================================================

(defun transform-multiply (tf1 tf2)
  "Multiply two transforms: TF1 * TF2.
   The result represents applying TF2 first, then TF1."
  (let ((result (make-transform))
        (rot1 (transform-rotation tf1))
        (rot2 (transform-rotation tf2))
        (trans1 (transform-translation tf1))
        (trans2 (transform-translation tf2)))

    ;; Result rotation = rot1 * rot2
    (dotimes (i 3)
      (dotimes (j 3)
        (let ((sum 0.0d0))
          (dotimes (k 3)
            (incf sum (* (aref rot1 i k) (aref rot2 k j))))
          (setf (aref (transform-rotation result) i j) sum))))

    ;; Result translation = rot1 * trans2 + trans1
    (dotimes (i 3)
      (let ((sum (aref trans1 i)))
        (dotimes (j 3)
          (incf sum (* (aref rot1 i j) (aref trans2 j))))
        (setf (aref (transform-translation result) i) sum)))

    result))

(defun transform-inverse (tf)
  "Compute the inverse of a transform.
   For rigid body transforms: inv([R t; 0 1]) = [R^T -R^T*t; 0 1]"
  (let ((result (make-transform))
        (rot (transform-rotation tf))
        (trans (transform-translation tf)))

    ;; Inverse rotation is transpose
    (dotimes (i 3)
      (dotimes (j 3)
        (setf (aref (transform-rotation result) i j)
              (aref rot j i))))

    ;; Inverse translation: -R^T * t
    (dotimes (i 3)
      (let ((sum 0.0d0))
        (dotimes (j 3)
          (decf sum (* (aref rot j i) (aref trans j))))
        (setf (aref (transform-translation result) i) sum)))

    result))

(defun transform-point (tf point)
  "Transform a 3D point by a transform.
   result = R * point + t"
  (let ((rot (transform-rotation tf))
        (trans (transform-translation tf))
        (result (make-array 3 :element-type 'double-float)))
    (dotimes (i 3)
      (let ((sum (aref trans i)))
        (dotimes (j 3)
          (incf sum (* (aref rot i j) (aref point j))))
        (setf (aref result i) sum)))
    result))

(defun transform-direction (tf direction)
  "Transform a direction vector by a transform's rotation only.
   result = R * direction"
  (let ((rot (transform-rotation tf))
        (result (make-array 3 :element-type 'double-float)))
    (dotimes (i 3)
      (let ((sum 0.0d0))
        (dotimes (j 3)
          (incf sum (* (aref rot i j) (aref direction j))))
        (setf (aref result i) sum)))
    result))

;;; ============================================================================
;;; RPY (Roll-Pitch-Yaw) conversions
;;; ============================================================================

(defun rpy-to-rotation (roll pitch yaw)
  "Convert RPY angles (in radians) to a 3x3 rotation matrix.
   Uses ZYX convention: R = Rz(yaw) * Ry(pitch) * Rx(roll)"
  (let ((cr (cos roll))
        (sr (sin roll))
        (cp (cos pitch))
        (sp (sin pitch))
        (cy (cos yaw))
        (sy (sin yaw))
        (rot (make-array '(3 3) :element-type 'double-float)))

    ;; First row
    (setf (aref rot 0 0) (* cy cp))
    (setf (aref rot 0 1) (- (* cy sp sr) (* sy cr)))
    (setf (aref rot 0 2) (+ (* cy sp cr) (* sy sr)))

    ;; Second row
    (setf (aref rot 1 0) (* sy cp))
    (setf (aref rot 1 1) (+ (* sy sp sr) (* cy cr)))
    (setf (aref rot 1 2) (- (* sy sp cr) (* cy sr)))

    ;; Third row
    (setf (aref rot 2 0) (- sp))
    (setf (aref rot 2 1) (* cp sr))
    (setf (aref rot 2 2) (* cp cr))

    rot))

(defun rotation-to-rpy (rot)
  "Convert a 3x3 rotation matrix to RPY angles (in radians).
   Uses ZYX convention."
  (let* ((sp (- (aref rot 2 0)))
         (cp (sqrt (+ (* (aref rot 0 0) (aref rot 0 0))
                      (* (aref rot 1 0) (aref rot 1 0)))))
         (roll 0.0d0)
         (pitch 0.0d0)
         (yaw 0.0d0))

    (if (> cp +epsilon+)
        ;; Normal case
        (progn
          (setf pitch (atan sp cp))
          (setf roll (atan (aref rot 2 1) (aref rot 2 2)))
          (setf yaw (atan (aref rot 1 0) (aref rot 0 0))))
        ;; Gimbal lock case
        (progn
          (setf pitch (atan sp cp))
          (setf roll (atan (- (aref rot 0 1)) (aref rot 1 1)))
          (setf yaw 0.0d0)))

    ;; Normalize negative zeros to positive zero
    (when (and (floatp roll) (= roll 0.0d0))
      (setf roll 0.0d0))
    (when (and (floatp pitch) (= pitch 0.0d0))
      (setf pitch 0.0d0))
    (when (and (floatp yaw) (= yaw 0.0d0))
      (setf yaw 0.0d0))

    (vector roll pitch yaw)))

(defun make-transform-from-rpy (roll pitch yaw x y z)
  "Create a transform from RPY angles (radians) and position."
  (let ((tf (make-transform)))
    (setf (transform-rotation tf) (rpy-to-rotation roll pitch yaw))
    (setf (aref (transform-translation tf) 0) x)
    (setf (aref (transform-translation tf) 1) y)
    (setf (aref (transform-translation tf) 2) z)
    tf))

;;; ============================================================================
;;; Transform output
;;; ============================================================================

(defun transform-to-string (tf)
  "Convert a transform to a string representation."
  (with-output-to-string (s)
    (format s "Transform:~%")
    (format s "  Rotation:~%")
    (dotimes (i 3)
      (format s "    [~12,6f ~12,6f ~12,6f]~%"
              (aref (transform-rotation tf) i 0)
              (aref (transform-rotation tf) i 1)
              (aref (transform-rotation tf) i 2)))
    (format s "  Translation: [~12,6f ~12,6f ~12,6f]~%"
            (aref (transform-translation tf) 0)
            (aref (transform-translation tf) 1)
            (aref (transform-translation tf) 2))))

(defun transform-to-list (tf)
  "Convert a transform to a list (x y z r p y) format."
  (let* ((rot (transform-rotation tf))
         (trans (transform-translation tf))
         (rpy (rotation-to-rpy rot)))
    (list (aref trans 0) (aref trans 1) (aref trans 2)
          (aref rpy 0) (aref rpy 1) (aref rpy 2))))

;;; ============================================================================
;;; Helper functions for CFFI
;;; ============================================================================

(defun creo-transform-origin (creo-transform)
  "Extract origin from a Creo transform. To be implemented with CFFI."
  ;; Placeholder - will be implemented when CFFI bindings are ready
  (when creo-transform
    ;; Expected to extract from foreign struct
    nil))

(defun creo-transform-matrix (creo-transform)
  "Extract matrix from a Creo transform. To be implemented with CFFI."
  ;; Placeholder - will be implemented when CFFI bindings are ready
  (when creo-transform
    ;; Expected to extract from foreign struct
    nil))
