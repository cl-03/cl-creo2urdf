;;; src/creo-ffi.lisp -- CFFI bindings for Creo Toolkit API

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; Load Creo Toolkit library
;;; ============================================================================

;; The Creo Toolkit DLL is typically located in:
;; %CREO_INSTALL_PATH%\Common Files\MCommon\<version>\Mcreo.dll
;; or the C++ Toolkit libraries in:
;; %CREO_INSTALL_PATH%\Common Files\MCode\i486_nt\obj\

(define-foreign-library creo-toolkit
  (:windows (:default "Mcode" "Mcreo"))
  (t (:default "libcreo-toolkit")))

;; Attempt to load if *creo-install-path* is set
(defvar *creo-install-path* nil
  "Path to Creo installation directory.")

(defvar *creo-library-loaded* nil
  "Whether the Creo toolkit library has been loaded.")

(defun load-creo-toolkit (&optional (path *creo-install-path*))
  "Load the Creo Toolkit library."
  (unless *creo-library-loaded*
    (when path
      (pushnew path cffi:*default-foreign-library-pathname-types* :test #'/=))
    (handler-case
        (progn
          (use-foreign-library creo-toolkit)
          (setf *creo-library-loaded* t)
          t)
      (error (e)
        (print-to-message-window (format nil "Failed to load Creo Toolkit: ~A" e) :warn)
        nil))))

;;; ============================================================================
;;; Foreign types
;;; ============================================================================

;; Basic types
(defctype pro-error :int)
(defctype pro-boolean :boolean)
(defctype pro-int :int)
(defctype pro-real :double)
(defctype pro-char :char)

;; Creo object handles (opaque pointers)
(defcstruct pro-app ())
(defcstruct pro-model ())
(defcstruct pro-assembly ())
(defcstruct pro-part ())
(defcstruct pro-feature ())
(defcstruct pro-solid ())
(defcstruct pro-axis ())
(defcstruct pro-csys ())
(defcstruct pro-surface ())
(defcstruct pro-curve ())
(defcstruct pro-datum ())
(defcstruct pro-component ())
(defcstruct pro-component-path ())
(defcstruct pro-transform3d ())
(defcstruct pro-mass-property ())
(defcstruct pro-unit ())
(defcstruct pro-material ())

;; String type
(defctype pro-name :char-array)
(defctype pro-pathname :char-array)

;; Array types
(defcstruct pro-array-int
  (size pro-int)
  (data :pointer))

(defcstruct pro-array-real
  (size pro-int)
  (data :pointer))

(defcstruct pro-array-char
  (size pro-int)
  (data :pointer))

;; 3D point
(defcstruct pro-point3d
  (x pro-real)
  (y pro-real)
  (z pro-real))

;; 3D vector (same layout as point)
(defcstruct pro-vector3d
  (x pro-real)
  (y pro-real)
  (z pro-real))

;; 3x3 matrix (row-major)
(defcstruct pro-matrix3d
  (m00 pro-real) (m01 pro-real) (m02 pro-real)
  (m10 pro-real) (m11 pro-real) (m12 pro-real)
  (m20 pro-real) (m21 pro-real) (m22 pro-real))

;; 4x4 transform matrix
(defcstruct pro-transform3d-full
  (rotation pro-matrix3d)
  (origin pro-point3d))

;; Feature type enumeration
(defcenum pro-feature-type
  (:none 0)
  (:pro-feat-type-protrusion 1)
  (:pro-feat-type-cut 2)
  (:pro-feat-type-hole 3)
  (:pro-feat-type-shell 4)
  (:pro-feat-type-datum-curve 5)
  (:pro-feat-type-datum-point 6)
  (:pro-feat-type-datum-axis 7)
  (:pro-feat-type-datum-csys 8)
  (:pro-feat-type-datum-plane 9)
  (:pro-feat-type-round 10)
  (:pro-feat-type-chamfer 11)
  (:pro-feat-type-rib 12)
  (:pro-feat-type-component 200)  ; Assembly component
  (:pro-feat-type-fastener 201))

;; Assembly constraint types (joint types)
(defcenum pro-asm-comp-set-type
  (:pro-asm-set-type-user-defined 0)
  (:pro-asm-set-type-align 1)
  (:pro-asm-set-type-mate 2)
  (:pro-asm-set-type-insert 3)
  (:pro-asm-set-type-origin 4)
  (:pro-asm-set-type-fixed 5)
  (:pro-asm-set-type-float 6)
  (:pro-asm-set-type-cylindrical 7)
  (:pro-asm-set-type-pivot 8)
  (:pro-asm-set-type-spherical 9)
  (:pro-asm-set-type-pivot-cylinder 10)
  (:pro-asm-set-type-slot 11)
  (:pro-asm-set-type-slider 12)  ; Prismatic
  (:pro-asm-set-type-bearing 13)
  (:pro-asm-set-type-ball 14)    ; Spherical/Ball
  (:pro-asm-set-type-rivet 15)
  (:pro-asm-set-type-weld 16)
  (:pro-asm-set-type-cone 17)
  (:pro-asm-set-type-tangent 18)
  (:pro-asm-set-type-edge-align 19)
  (:pro-asm-set-type-pivot-tangent 20)
  (:pro-asm-set-type-pin 21)     ; Revolute
  (:pro-asm-set-type-general 22)
  (:pro-asm-set-type-hardened 23)
  (:pro-asm-set-type-shaft 24)
  (:pro-asm-set-type-planar 25)
  (:pro-asm-set-type-angle 26)
  (:pro-asm-set-type-subassembly 27)
  (:pro-asm-set-type-belt 28)
  (:pro-asm-set-type-gear 29)
  (:pro-asm-set-type-cam 200))

;; Model type enumeration
(defcenum pro-model-type
  (:pro-mdl-inactive 0)
  (:pro-mdl-part 1)
  (:pro-mdl-assembly 2)
  (:pro-mdl-drawing 4)
  (:pro-mdl-format 8)
  (:pro-mdl-mark 16)
  (:pro-mdl-object 32))

;; Model item types
(defcenum pro-model-item-type
  (:pro-item-unknown 0)
  (:pro-item-feature 1)
  (:pro-item-datum 2)
  (:pro-item-surface 3)
  (:pro-item-curve 4)
  (:pro-item-axis 5)
  (:pro-item-csys 6)
  (:pro-item-note 7)
  (:pro-item-dimension 8)
  (:pro-item-ref-dimension 9)
  (:pro-item-surf-dimension 10)
  (:pro-item-comment 11)
  (:pro-item-vertex 12)
  (:pro-item-edge 13)
  (:pro-item-3d-curve 14)
  (:pro-item-3d-surface 15)
  (:pro-item-geom-tolerance 16)
  (:pro-item-finish-dimension 17)
  (:pro-item-intersect 18)
  (:pro-item-2d-contour 19)
  (:pro-item-bend-note 20)
  (:pro-item-flat-pattern 21)
  (:pro-item-table 22)
  (:pro-item-bend-table 23)
  (:pro-item-gtol-datum 24)
  (:pro-item-sphere-quat 25)
  (:pro-item-body 26))

;; Mass property status
(defcenum pro-mass-property-status
  (:pro-mass-prop-not-assigned 0)
  (:pro-mass-prop-assigned 1)
  (:pro-mass-prop-calculated 2))

;; Mass property structure
(defcstruct pro-mass-property-values
  (mass pro-real)
  (volume pro-real)
  (area pro-real)
  (density pro-real)
  (gravity-center pro-point3d)
  (inertia-tensor pro-matrix3d))

;;; ============================================================================
;;; Error codes
;;; ============================================================================

(defconstant +pro-tk-no-error+ 0)
(defconstant +pro-tk-general-error+ 1)
(defconstant +pro-tk-bad-inputs+ 2)
(defconstant +pro-tk-e-not-found+ 3)
(defconstant +pro-tk-e-access-denied+ 4)

;;; ============================================================================
;;; Session functions
;;; ============================================================================

;; Get current session (returns ProMdl which could be ProAssembly)
(defcfun ("ProCurrentModelGet" %pro-current-model-get) pro-error
  (model :pointer))

(defun pro-current-model-get ()
  "Get the current model in the session."
  (with-foreign-object (model :pointer)
    (let ((err (%pro-current-model-get model)))
      (if (= err +pro-tk-no-error+)
          (mem-ref model :pointer)
          (values nil err)))))

;; Get session pointer
(defcfun ("ProSessionGet" %pro-session-get) :pointer)

;;; ============================================================================
;;; Model functions
;;; ============================================================================

;; Get model type
(defcfun ("ProModelTypeGet" %pro-model-type-get) pro-error
  (model :pointer)
  (type :pointer))

(defun pro-model-type-get (model)
  "Get the type of a model."
  (with-foreign-object (type :int)
    (let ((err (%pro-model-type-get model type)))
      (if (= err +pro-tk-no-error+)
          (mem-ref type :int)
          :pro-mdl-inactive)))))

;; Get model name
(defcfun ("ProModelNameGet" %pro-model-name-get) pro-error
  (model :pointer)
  (name :pointer))

(defun pro-model-name-get (model)
  "Get the name of a model."
  (with-foreign-object (name :char 256)
    (let ((err (%pro-model-name-get model name)))
      (if (= err +pro-tk-no-error+)
          (foreign-string-to-lisp name)
          (error 'creo-error
                 :message "Failed to get model name"
                 :error-code err)))))

;; Get model full name (with extension)
(defcfun ("ProModelFullnameGet" %pro-model-fullname-get) pro-error
  (model :pointer)
  (name :pointer))

;; List features in a model
(defcfun ("ProModelfeatureList" %pro-model-feature-list) pro-error
  (model :pointer)
  (features :pointer))

;; List model items (axes, csyss, etc.)
(defcfun ("ProModelItemToList" %pro-model-item-to-list) pro-error
  (model :pointer)
  (type pro-model-item-type)
  (items :pointer))

;; Retrieve model from descriptor
(defcfun ("ProModelRetrieve" %pro-model-retrieve) pro-error
  (descr :pointer)
  (model :pointer))

;;; ============================================================================
;;; Assembly functions
;;; ============================================================================

(defcfun ("ProAsmComponentGet" %pro-assembly-component-get) pro-error
  (asm :pointer)
  (feat :pointer)
  (comp :pointer))

(defcfun ("ProAsmComponentTrfGet" %pro-assembly-component-trf-get) pro-error
  (asm :pointer)
  (comp :pointer)
  (trf :pointer))

(defcfun ("ProAsmComponentList" %pro-assembly-component-list) pro-error
  (asm :pointer)
  (comps :pointer))

;;; ============================================================================
;;; Feature functions
;;; ============================================================================

(defcfun ("ProFeatureTypeGet" %pro-feature-type-get) pro-error
  (feat :pointer)
  (type :pointer))

(defun pro-feature-type-get (feat)
  "Get feature type."
  (with-foreign-object (type :int)
    (let ((err (%pro-feature-type-get feat type)))
      (if (= err +pro-tk-no-error+)
          (mem-ref type :int)
          :none)))))

(defcfun ("ProFeatureNameGet" %pro-feature-name-get) pro-error
  (feat :pointer)
  (name :pointer))

(defcfun ("ProFeatureIdGet" %pro-feature-id-get) pro-error
  (feat :pointer)
  (id :pointer))

;;; ============================================================================
;;; Component functions
;;; ============================================================================

(defcfun ("ProComponentModelGet" %pro-component-model-get) pro-error
  (comp :pointer)
  (model :pointer))

(defcfun ("ProComponentParentGet" %pro-component-parent-get) pro-error
  (comp :pointer)
  (parent :pointer))

(defcfun ("ProComponentChildrenGet" %pro-component-children-get) pro-error
  (comp :pointer)
  (children :pointer))

;;; ============================================================================
;;; Solid functions
;;; ============================================================================

(defcfun ("ProSolidMassPropertyGet" %pro-solid-mass-property-get) pro-error
  (solid :pointer)
  (massprop :pointer)
  (values :pointer))

(defcfun ("ProSolidVolumeGet" %pro-solid-volume-get) pro-error
  (solid :pointer)
  (volume :pointer))

;;; ============================================================================
;;; Datum functions
;;; ============================================================================

(defcfun ("ProAxisDataGet" %pro-axis-data-get) pro-error
  (axis :pointer)
  (data :pointer))

(defcfun ("ProCsysTransformGet" %pro-csys-transform-get) pro-error
  (csys :pointer)
  (trf :pointer))

;;; ============================================================================
;;; Memory management
;;; ============================================================================

(defcfun ("ProArrayFree" %pro-array-free) pro-error
  (array :pointer))

(defcfun ("ProWstringFree" %pro-wstring-free) pro-error
  (str :pointer))

;;; ============================================================================
;;; High-level wrapper functions
;;; ============================================================================

(defun get-current-model ()
  "Get the currently active model in Creo session."
  (multiple-call (values model err)
    (pro-current-model-get))
  (unless model
    (error 'creo-error :message "Failed to get current model" :error-code err))
  model)

(defun get-model-name (model)
  "Get the name of a model."
  (pro-model-name-get model))

(defun get-model-type (model)
  "Get the type of a model (part or assembly)."
  (let ((type (pro-model-type-get model)))
    (case type
      (1 :part)
      (2 :assembly)
      (otherwise :unknown)))))

(defun model-is-assembly (model)
  "Check if a model is an assembly."
  (eq (get-model-type model) :assembly))

(defun model-is-part (model)
  "Check if a model is a part."
  (eq (get-model-type model) :part))

(defun get-solid-mass-properties (solid)
  "Get mass properties of a solid body.
   Returns a plist with :mass, :volume, :center-of-gravity, :inertia-tensor."
  (with-foreign-object (values '(:struct pro-mass-property-values))
    (let ((err (%pro-solid-mass-property-get solid (null-pointer) values)))
      (if (= err +pro-tk-no-error+)
          (with-foreign-slots ((mass volume gravity-center inertia-tensor)
                               values (:struct pro-mass-property-values))
            (list :mass (mem-ref mass :double)
                  :volume (mem-ref volume :double)
                  :center-of-gravity (let ((gc gravity-center))
                                       (with-foreign-slots ((x y z) gc (:struct pro-point3d))
                                         (vector (mem-ref x :double)
                                                 (mem-ref y :double)
                                                 (mem-ref z :double))))
                  :inertia-tensor inertia-tensor))
          (error 'creo-error
                 :message "Failed to get mass properties"
                 :error-code err)))))

;;; ============================================================================
;;; ProToolkit initialization
;;; ============================================================================

(defun initialize-protk ()
  "Initialize ProToolkit (called when loading DLL in Creo)."
  (print-to-message-window "cl-creo2urdf: ProToolkit initialized"))

(defun finalize-protk ()
  "Finalize ProToolkit (called when unloading DLL)."
  (print-to-message-window "cl-creo2urdf: ProToolkit finalized"))
