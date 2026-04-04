;;; src/creo-ffi.lisp -- CFFI bindings for Creo Bridge C API

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; Load Creo Bridge library
;;; ============================================================================

(define-foreign-library creo-bridge
  (:windows (:default "creo_bridge"))
  (t (:default "libcreo_bridge")))

(defvar *bridge-loaded* nil
  "Whether the Creo bridge library has been loaded.")

(defvar *creo-install-path* nil
  "Path to Creo installation directory.")

;; Store library search paths (used on Windows)
(defvar *creo-library-paths* nil
  "List of paths to search for Creo libraries.")

(defun load-creo-bridge (&optional (path *creo-install-path*))
  "Load the Creo Bridge library."
  (unless *bridge-loaded*
    (when path
      (pushnew path *creo-library-paths* :test #'string=)
      ;; Add to Windows PATH environment variable for DLL loading
      #+windows
      (let* ((current-path (or (sb-ext:posix-getenv "PATH") ""))
             (new-path (if (find path current-path :test #'char-equal)
                           current-path
                           (concatenate 'string path ";" current-path))))
        (setf (sb-ext:posix-getenv "PATH") new-path)))
    (handler-case
        (progn
          (use-foreign-library creo-bridge)
          (setf *bridge-loaded* t)
          (print-to-message-window "Creo Bridge library loaded successfully"))
      (error (e)
        (print-to-message-window (format nil "Failed to load Creo Bridge: ~A" e) :warn)
        nil))))

(defun unload-creo-bridge ()
  "Unload the Creo Bridge library."
  (when *bridge-loaded*
    (setf *bridge-loaded* nil)
    (print-to-message-window "Creo Bridge library unloaded")))

;;; ============================================================================
;;; Foreign types
;;; ============================================================================

(defctype creo-error :int)
(defctype creo-handle :pointer)
(defctype creo-model-handle :pointer)
(defctype creo-assembly-handle :pointer)
(defctype creo-feature-handle :pointer)
(defctype creo-component-handle :pointer)
(defctype creo-solid-handle :pointer)
(defctype creo-axis-handle :pointer)
(defctype creo-csys-handle :pointer)
(defctype creo-element-tree-handle :pointer)

;; Error codes
(defconstant +creo-ok+ 0)
(defconstant +creo-error-general+ -1)
(defconstant +creo-error-not-found+ -2)
(defconstant +creo-error-invalid-input+ -3)
(defconstant +creo-error-no-session+ -4)
(defconstant +creo-error-no-model+ -5)
(defconstant +creo-error-feature-unsupported+ -6)
(defconstant +creo-error-export-failed+ -7)

;; Joint types
(defconstant +creo-joint-none+ -1)
(defconstant +creo-joint-revolute+ 21)
(defconstant +creo-joint-prismatic+ 12)
(defconstant +creo-joint-spherical+ 14)
(defconstant +creo-joint-fixed+ 5)

;; Model types
(defconstant +creo-mdl-part+ 1)
(defconstant +creo-mdl-assembly+ 2)

;;; ============================================================================
;;; Foreign structs
;;; ============================================================================

(defcstruct creo-transform
  "4x4 homogeneous transform matrix"
  (rotation (:array :double 9))
  (translation (:array :double 3)))

(defcstruct creo-mass-property
  "Mass property values"
  (mass :double)
  (volume :double)
  (com-x :double)
  (com-y :double)
  (com-z :double)
  (inertia-xx :double)
  (inertia-xy :double)
  (inertia-xz :double)
  (inertia-yx :double)
  (inertia-yy :double)
  (inertia-yz :double)
  (inertia-zx :double)
  (inertia-zy :double)
  (inertia-zz :double))

(defcstruct creo-axis-data
  "Axis datum information"
  (origin (:array :double 3))
  (direction (:array :double 3))
  (length :double))

(defcstruct creo-joint-info
  "Joint information extracted from ElementTree"
  (datum-name (:array :char 256))
  (parent-link-name (:array :char 256))
  (child-link-name (:array :char 256))
  (joint-type :int)
  (min-limit :double)
  (max-limit :double)
  (damping :double)
  (friction :double))

;;; ============================================================================
;;; Initialization functions
;;; ============================================================================

(defcfun ("CreoBridge_Initialize" %creo-bridge-initialize) creo-error)

(defun creo-bridge-initialize ()
  "Initialize the Creo Bridge library."
  (let ((result (%creo-bridge-initialize)))
    (if (= result +creo-ok+)
        (progn
          (print-to-message-window "Creo Bridge initialized")
          t)
        (progn
          (print-to-message-window (format nil "Failed to initialize Creo Bridge: ~A"
                                           (creo-bridge-get-error-string result))
                                   :warn)
          nil))))

(defcfun ("CreoBridge_Shutdown" %creo-bridge-shutdown) creo-error)

(defun creo-bridge-shutdown ()
  "Shutdown the Creo Bridge library."
  (%creo-bridge-shutdown))

(defcfun ("CreoBridge_IsInitialized" %creo-bridge-is-initialized) :boolean)

(defcfun ("CreoBridge_IsCreoRunning" %creo-bridge-is-creo-running) :boolean)

(defun creo-is-running ()
  "Check if Creo is currently running."
  (%creo-bridge-is-creo-running))

;;; ============================================================================
;;; Session functions
;;; ============================================================================

(defcfun ("CreoBridge_GetSession" %creo-bridge-get-session) creo-handle)

(defcfun ("CreoBridge_GetCurrentModel" %creo-bridge-get-current-model) creo-model-handle)

(defun get-current-model ()
  "Get the current active Creo model."
  (let ((model (%creo-bridge-get-current-model)))
    (if (null-pointer-p model)
        (progn
          (print-to-message-window "No active Creo model" :warn)
          nil)
        model)))

;;; ============================================================================
;;; Model functions
;;; ============================================================================

(defcfun ("CreoBridge_ModelGetType" %creo-bridge-model-get-type) creo-error
  (model creo-model-handle)
  (type :pointer))

(defun model-get-type (model)
  "Get model type (part or assembly)."
  (with-foreign-object (type :int)
    (let ((err (%creo-bridge-model-get-type model type)))
      (if (= err +creo-ok+)
          (let ((t-value (mem-ref type :int)))
            (cond
              ((= t-value +creo-mdl-part+) :part)
              ((= t-value +creo-mdl-assembly+) :assembly)
              (t :unknown)))
          :unknown))))

(defcfun ("CreoBridge_ModelGetName" %creo-bridge-model-get-name) creo-error
  (model creo-model-handle)
  (name :pointer)
  (max-len :int))

(defun model-get-name (model)
  "Get model name."
  (with-foreign-output-to-string (name 256)
    (%creo-bridge-model-get-name model name 256)))

(defcfun ("CreoBridge_ModelIsAssembly" %creo-bridge-model-is-assembly) :boolean
  (model creo-model-handle))

(defcfun ("CreoBridge_ModelIsPart" %creo-bridge-model-is-part) :boolean
  (model creo-model-handle))

;;; ============================================================================
;;; Assembly functions
;;; ============================================================================

(defcfun ("CreoBridge_AssemblyGetComponentCount" %creo-bridge-assembly-get-component-count) creo-error
  (asm creo-assembly-handle)
  (count :pointer))

(defcfun ("CreoBridge_AssemblyGetComponent" %creo-bridge-assembly-get-component) creo-error
  (asm creo-assembly-handle)
  (index :int)
  (comp :pointer))

(defun assembly-get-components (asm)
  "Get list of components in an assembly."
  (with-foreign-object (count :int)
    (let ((err (%creo-bridge-assembly-get-component-count asm count)))
      (unless (= err +creo-ok+)
        (return-from assembly-get-components nil))
      (let ((n (mem-ref count :int))
            (components nil))
        (dotimes (i n)
          (with-foreign-object (comp :pointer)
            (when (= (%creo-bridge-assembly-get-component asm i comp) +creo-ok+)
              (push (mem-ref comp :pointer) components))))
        (nreverse components)))))

;;; ============================================================================
;;; Feature functions
;;; ============================================================================

(defcfun ("CreoBridge_ModelGetFeatureCount" %creo-bridge-model-get-feature-count) creo-error
  (model creo-model-handle)
  (count :pointer))

(defcfun ("CreoBridge_ModelGetFeature" %creo-bridge-model-get-feature) creo-error
  (model creo-model-handle)
  (index :int)
  (feat :pointer))

(defun model-get-features (model)
  "Get list of features in a model."
  (with-foreign-object (count :int)
    (let ((err (%creo-bridge-model-get-feature-count model count)))
      (unless (= err +creo-ok+)
        (return-from model-get-features nil))
      (let ((n (mem-ref count :int))
            (features nil))
        (dotimes (i n)
          (with-foreign-object (feat :pointer)
            (when (= (%creo-bridge-model-get-feature model i feat) +creo-ok+)
              (push (mem-ref feat :pointer) features))))
        (nreverse features)))))

;;; ============================================================================
;;; ElementTree functions
;;; ============================================================================

(defcfun ("CreoBridge_FeatureGetElementTree" %creo-bridge-feature-get-element-tree) creo-error
  (feat creo-feature-handle)
  (tree :pointer))

(defcfun ("CreoBridge_ElementTreeGetJointInfo" %creo-bridge-element-tree-get-joint-info) creo-error
  (feat creo-feature-handle)
  (info :pointer))

(defun feature-get-joint-info (feat)
  "Extract joint information from a feature's element tree."
  (with-foreign-object (info 'creo-joint-info)
    (let ((err (%creo-bridge-element-tree-get-joint-info feat info)))
      (if (= err +creo-ok+)
          (with-foreign-slots ((datum-name parent-link-name child-link-name
                                           joint-type min-limit max-limit
                                           damping friction)
                               info (:struct creo-joint-info))
            (list :datum-name (foreign-string-to-lisp datum-name)
                  :parent-link-name (foreign-string-to-lisp parent-link-name)
                  :child-link-name (foreign-string-to-lisp child-link-name)
                  :joint-type (case (mem-ref joint-type :int)
                                (+creo-joint-revolute :revolute)
                                (+creo-joint-prismatic :prismatic)
                                (+creo-joint-spherical :spherical)
                                (+creo-joint-fixed :fixed)
                                (t :none))
                  :min-limit (mem-ref min-limit :double)
                  :max-limit (mem-ref max-limit :double)
                  :damping (mem-ref damping :double)
                  :friction (mem-ref friction :double)))
          nil))))

;;; ============================================================================
;;; Solid functions
;;; ============================================================================

(defcfun ("CreoBridge_ModelAsSolid" %creo-bridge-model-as-solid) creo-solid-handle
  (model creo-model-handle))

(defcfun ("CreoBridge_SolidGetMassProperty" %creo-bridge-solid-get-mass-property) creo-error
  (solid creo-solid-handle)
  (props :pointer))

(defun solid-get-mass-property (model)
  "Get mass properties of a solid model."
  (let ((solid (%creo-bridge-model-as-solid model)))
    (when (null-pointer-p solid)
      (return-from solid-get-mass-property nil))
    (with-foreign-object (props 'creo-mass-property)
      (let ((err (%creo-bridge-solid-get-mass-property solid props)))
        (if (= err +creo-ok+)
            (with-foreign-slots ((mass volume
                                     com-x com-y com-z
                                     inertia-xx inertia-xy inertia-xz
                                     inertia-yx inertia-yy inertia-yz
                                     inertia-zx inertia-zy inertia-zz)
                                 props (:struct creo-mass-property))
              (list :mass (mem-ref mass :double)
                    :volume (mem-ref volume :double)
                    :center-of-gravity (vector (mem-ref com-x :double)
                                               (mem-ref com-y :double)
                                               (mem-ref com-z :double))
                    :inertia-tensor (make-array '(3 3) :element-type 'double-float
                                                 :initial-contents
                                                 (list (list (mem-ref inertia-xx :double)
                                                             (mem-ref inertia-xy :double)
                                                             (mem-ref inertia-xz :double))
                                                       (list (mem-ref inertia-yx :double)
                                                             (mem-ref inertia-yy :double)
                                                             (mem-ref inertia-yz :double))
                                                       (list (mem-ref inertia-zx :double)
                                                             (mem-ref inertia-zy :double)
                                                             (mem-ref inertia-zz :double))))))
            nil)))))

(defcfun ("CreoBridge_SolidIsSkeleton" %creo-bridge-solid-is-skeleton) :boolean
  (solid creo-solid-handle))

;;; ============================================================================
;;; Datum functions
;;; ============================================================================

(defcfun ("CreoBridge_ModelGetAxisCount" %creo-bridge-model-get-axis-count) creo-error
  (model creo-model-handle)
  (count :pointer))

(defcfun ("CreoBridge_ModelGetAxis" %creo-bridge-model-get-axis) creo-error
  (model creo-model-handle)
  (index :int)
  (axis :pointer))

(defcfun ("CreoBridge_AxisGetName" %creo-bridge-axis-get-name) creo-error
  (axis creo-axis-handle)
  (name :pointer)
  (max-len :int))

(defcfun ("CreoBridge_AxisGetData" %creo-bridge-axis-get-data) creo-error
  (axis creo-axis-handle)
  (data :pointer))

(defun model-get-axes (model)
  "Get list of axes in a model."
  (with-foreign-object (count :int)
    (let ((err (%creo-bridge-model-get-axis-count model count)))
      (unless (= err +creo-ok+)
        (return-from model-get-axes nil))
      (let ((n (mem-ref count :int))
            (axes nil))
        (dotimes (i n)
          (with-foreign-object (axis :pointer)
            (when (= (%creo-bridge-model-get-axis model i axis) +creo-ok+)
              (with-foreign-output-to-string (name 256)
                (%creo-bridge-axis-get-name (mem-ref axis :pointer) name 256))
              (push (cons (foreign-string-to-lisp name) (mem-ref axis :pointer)) axes))))
        (nreverse axes)))))

(defcfun ("CreoBridge_ModelGetCsysCount" %creo-bridge-model-get-csys-count) creo-error
  (model creo-model-handle)
  (count :pointer))

(defcfun ("CreoBridge_ModelGetCsys" %creo-bridge-model-get-csys) creo-error
  (model creo-model-handle)
  (index :int)
  (csys :pointer))

(defcfun ("CreoBridge_CsysGetName" %creo-bridge-csys-get-name) creo-error
  (csys creo-csys-handle)
  (name :pointer)
  (max-len :int))

(defcfun ("CreoBridge_CsysGetTransform" %creo-bridge-csys-get-transform) creo-error
  (csys creo-csys-handle)
  (transform :pointer))

(defun model-get-csys-list (model)
  "Get list of coordinate systems in a model."
  (with-foreign-object (count :int)
    (let ((err (%creo-bridge-model-get-csys-count model count)))
      (unless (= err +creo-ok+)
        (return-from model-get-csys-list nil))
      (let ((n (mem-ref count :int))
            (csyss nil))
        (dotimes (i n)
          (with-foreign-object (csys :pointer)
            (when (= (%creo-bridge-model-get-csys model i csys) +creo-ok+)
              (with-foreign-output-to-string (name 256)
                (%creo-bridge-csys-get-name (mem-ref csys :pointer) name 256))
              (push (cons (foreign-string-to-lisp name) (mem-ref csys :pointer)) csyss))))
        (nreverse csyss)))))

(defun csys-get-transform (csys)
  "Get transform of a coordinate system."
  (with-foreign-object (transform 'creo-transform)
    (let ((err (%creo-bridge-csys-get-transform csys transform)))
      (if (= err +creo-ok+)
          (with-foreign-slots ((rotation translation)
                               transform (:struct creo-transform))
            (let ((rot (make-array '(3 3) :element-type 'double-float))
                  (trans (make-array 3 :element-type 'double-float)))
              ;; Copy rotation - rotation is an inline array of 9 doubles
              (dotimes (i 9)
                (setf (aref rot (floor i 3) (mod i 3))
                      (cffi:foreign-aref rotation i)))
              ;; Copy translation - translation is an inline array of 3 doubles
              (dotimes (i 3)
                (setf (aref trans i)
                      (cffi:foreign-aref translation i)))
              (make-transform rot trans)))
          (identity-transform)))))

;;; ============================================================================
;;; Mesh export functions
;;; ============================================================================

(defcfun ("CreoBridge_ExportMeshSTLBinary" %creo-bridge-export-mesh-stl-binary) creo-error
  (model creo-model-handle)
  (csys-name :string)
  (output-file :string)
  (quality :int))

(defcfun ("CreoBridge_ExportMeshSTLAscii" %creo-bridge-export-mesh-stl-ascii) creo-error
  (model creo-model-handle)
  (csys-name :string)
  (output-file :string)
  (quality :int))

(defcfun ("CreoBridge_ExportMeshSTEP" %creo-bridge-export-mesh-step) creo-error
  (model creo-model-handle)
  (output-file :string))

(defun export-mesh (model output-file &key (format :stl-binary) (quality 3) csys-name)
  "Export mesh from a model."
  (let ((csys (or csys-name "")))
    (case format
      (:stl-binary
       (%creo-bridge-export-mesh-stl-binary model csys output-file quality))
      (:stl-ascii
       (%creo-bridge-export-mesh-stl-ascii model csys output-file quality))
      (:step
       (%creo-bridge-export-mesh-step model output-file))
      (t (error "Unknown mesh format: ~A" format)))))

;;; ============================================================================
;;; Error handling
;;; ============================================================================

(defcfun ("CreoBridge_GetLastError" %creo-bridge-get-last-error) :string)

(defcfun ("CreoBridge_GetErrorString" %creo-bridge-get-error-string) :string
  (error creo-error))

(defun creo-bridge-get-last-error ()
  "Get last error message from Creo Bridge."
  (%creo-bridge-get-last-error))

(defun creo-error-string (code)
  "Get error string for an error code."
  (%creo-bridge-get-error-string code))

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
      (pushnew path *creo-library-paths* :test #'string=)
      ;; Add to Windows PATH environment variable for DLL loading
      #+windows
      (let* ((current-path (or (sb-ext:posix-getenv "PATH") ""))
             (new-path (if (find path current-path :test #'char-equal)
                           current-path
                           (concatenate 'string path ";" current-path))))
        (setf (sb-ext:posix-getenv "PATH") new-path)))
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
;; These are forward declarations for opaque C structs
(defcstruct pro-app)
(defcstruct pro-model)
(defcstruct pro-assembly)
(defcstruct pro-part)
(defcstruct pro-feature)
(defcstruct pro-solid)
(defcstruct pro-axis)
(defcstruct pro-csys)
(defcstruct pro-surface)
(defcstruct pro-curve)
(defcstruct pro-datum)
(defcstruct pro-component)
(defcstruct pro-component-path)
(defcstruct pro-transform3d)
(defcstruct pro-mass-property)
(defcstruct pro-unit)
(defcstruct pro-material)

;; String types (fixed-size char arrays)
(defctype pro-name (:array :char 256))
(defctype pro-pathname (:array :char 512))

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
          :pro-mdl-inactive))))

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
          :none))))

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
;; Note: get-current-model is already defined earlier in the file (line 173)

(defun get-model-name (model)
  "Get the name of a model."
  (pro-model-name-get model))

(defun get-model-type (model)
  "Get the type of a model (part or assembly)."
  (let ((type (pro-model-type-get model)))
    (case type
      (1 :part)
      (2 :assembly)
      (otherwise :unknown))))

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

;;; ============================================================================
;;; Stub implementations for missing functions
;;; ============================================================================

;; Stub for creo-bridge-get-error-string (used before defined)
(defun creo-bridge-get-error-string (code)
  "Get error string for a Creo Bridge error code."
  (format nil "Creo Bridge error code: ~A" code))

;; Stub for transform utilities
(defun creo-transform-matrix (transform)
  "Extract 4x4 matrix from Creo transform struct."
  (declare (ignore transform))
  (make-array '(4 4) :element-type 'double-float :initial-element 1.0d0))

(defun creo-transform-origin (transform)
  "Extract origin vector from Creo transform struct."
  (declare (ignore transform))
  (make-array 3 :element-type 'double-float :initial-element 0.0d0))

;; Stub for with-foreign-output-to-string (would need CFFI implementation)
(defmacro with-foreign-output-to-string ((var-ptr size) &body body)
  "Macro for writing to a foreign string buffer.
   PTR-VAR is bound to a foreign char* pointer.
   SIZE is the buffer size."
  (let ((buffer (gensym "BUFFER")))
    `(let ((,buffer (make-array ,size :element-type '(unsigned-byte 8))))
       (setf ,var-ptr (foreign-array-pointer ,buffer))
       ,@body)))

;; Stub for NAME variable (used in creo-ffi)
(defvar *name-buffer* ""
  "Buffer for name strings.")

;; Stub for axis-related functions
(defun list-model-axes (model)
  "List axes in a model.
   Returns list of (name . handle) pairs."
  (declare (ignore model))
  nil)

(defun extract-axis-data (axis handle scale)
  "Extract axis data from Creo model."
  (declare (ignore axis handle scale))
  (make-transform))

(defun list-model-csys (model)
  "List coordinate systems in a model."
  (declare (ignore model))
  nil)
