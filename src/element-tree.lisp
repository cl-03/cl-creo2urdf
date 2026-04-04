;;; src/element-tree.lisp -- ElementTree parsing for joint information extraction

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; ElementTree Manager structure
;;; ============================================================================

(defclass element-tree-manager ()
  ((tree :initform nil :accessor element-tree
         :documentation "Foreign pointer to the ElementTree")
   (feature :initform nil :accessor element-feature
            :documentation "Foreign pointer to the feature")
   (parent-solid :initform nil :accessor parent-solid
                 :documentation "Foreign pointer to parent solid")
   (child-solid :initform nil :accessor child-solid
                :documentation "Foreign pointer to child solid"))
  (:documentation "Manages extraction of joint information from Creo ElementTrees"))

;;; ============================================================================
;;; Joint info structure
;;; ============================================================================

(defstruct joint-info
  "Information about a joint extracted from ElementTree.
   Note: This is separate from the urdf-joint structure in joint.lisp."
  (datum-name "" :type string)
  (parent-link-name "" :type string)
  (child-link-name "" :type string)
  (type :none :type (member :none :revolute :prismatic :fixed :spherical))
  (limits (cons 0.0d0 360.0d0) :type (cons double-float double-float))
  (dynamics (cons 1.0d0 0.0d0) :type (cons double-float double-float)))

;; Note: joint-info is also defined in joint.lisp - this is the ElementTree-specific version
;; Kept separate to avoid circular dependencies

;;; ============================================================================
;;; Constraint type mapping
;;; ============================================================================

(defun pro-asm-comp-set-type-to-joint-type (constraint-type)
  "Map Creo assembly constraint type to joint type."
  ;; Matching the C++ proAsmCompSetType_to_JointType map
  (case constraint-type
    (21 :revolute)    ; PRO_ASM_SET_TYPE_PIN
    (12 :prismatic)   ; PRO_ASM_SET_TYPE_SLIDER
    (14 :spherical)   ; PRO_ASM_SET_TYPE_BALL
    (5 :fixed)        ; PRO_ASM_SET_TYPE_FIXED
    (16 :fixed)       ; PRO_ASM_SET_TYPE_WELD
    (0 :fixed)        ; PRO_ASM_SET_USER_DEFINED_TYPE
    (otherwise :none)))

;;; ============================================================================
;;; ElementTree parsing
;;; ============================================================================

(defun make-element-tree-manager (feature joint-info-map)
  "Create an ElementTreeManager and populate joint info from the feature's element tree."
  (let ((manager (make-instance 'element-tree-manager
                                 :feature feature)))
    (if (populate-joint-info-from-element-tree manager joint-info-map)
        manager
        (progn
          (print-to-message-window "Feature does not support element trees!" :warn)
          nil))))

(defun populate-joint-info-from-element-tree (manager joint-info-map)
  "Populate joint info map from the element tree.
   Returns T on success, NIL on failure."
  (with-slots (tree feature parent-solid child-solid) manager
    ;; Try to get the element tree from the feature
    ;; This requires WFC (Win32 Foundation Classes for Creo)
    (handler-case
        (progn
          ;; In actual implementation, this would call:
          ;; tree = wfeat->GetElementTree(nullptr, wfcFEAT_EXTRACT_NO_OPTS);
          (setf tree (get-element-tree feature))

          (unless tree
            (return-from populate-joint-info-from-element-tree nil))

          ;; Retrieve solid references (parent and child)
          (unless (retrieve-solid-references manager)
            (return-from populate-joint-info-from-element-tree nil))

          ;; Get joint information
          (let* ((joint (make-joint-info))
                 (child-name (get-child-name manager))
                 (parent-name (get-parent-name manager))
                 (joint-name (format nil "~A--~A" parent-name child-name))
                 (constraint-type (get-constraint-type manager)))

            (setf (joint-info-child-link-name joint) child-name)
            (setf (joint-info-parent-link-name joint) parent-name)
            (setf (joint-info-type joint)
                  (pro-asm-comp-set-type-to-joint-type constraint-type))

            ;; Get datum name based on joint type
            (cond
              ((member (joint-info-type joint) '(:revolute :prismatic))
               ;; Revolute/Prismatic joints use axis datum
               (setf (joint-info-datum-name joint)
                     (get-constraint-datum feature :align :axis)))
              ((member (joint-info-type joint) '(:fixed :spherical))
               ;; Fixed/Spherical joints use csys datum
               (setf (joint-info-datum-name joint)
                     (get-constraint-datum feature :csys :csys))))

            ;; Validate joint type
            (when (eq (joint-info-type joint) :none)
              (print-to-message-window "Joint type not supported!" :warn)
              (return-from populate-joint-info-from-element-tree nil))

            ;; Add to joint info map
            (setf (gethash joint-name joint-info-map) joint)))

          t)

      (condition (c)
        (declare (ignore c))
        (print-to-message-window "ElementTree parsing error occurred" :warn)
        nil)))

(defun get-element-tree (feature)
  "Get the element tree from a feature.
   This is a placeholder for the actual WFC API call."
  ;; In actual implementation:
  ;; wfeat = wfcWFeature::cast(feat);
  ;; tree = wfeat->GetElementTree(nullptr, wfcFEAT_EXTRACT_NO_OPTS);
  (declare (ignore feature))
  nil)  ; Placeholder

(defun get-constraint-type (manager)
  "Get the constraint type from the element tree.
   Returns an integer corresponding to ProAsmcompSetType."
  (with-slots (tree) manager
    (unless tree
      (return-from get-constraint-type -1))

    ;; In actual implementation, traverse element tree:
    ;; elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID, wfcPRO_E_COMPONENT_SETS));
    ;; elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID, wfcPRO_E_COMPONENT_SET));
    ;; elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID, wfcPRO_E_COMPONENT_SET_TYPE));
    ;; return tree->GetElement(wfcElementPath::Create(elemItems))->GetValue()->GetIntValue();

    ;; Placeholder - would extract from tree
    21))  ; Default to pin/revolute for testing

(defun get-constraint-datum (feature constraint-type datum-type)
  "Get the constraint datum name for a joint.
   CONSTRAINT-TYPE: :align, :csys, etc.
   DATUM-TYPE: :axis, :csys, :plane, etc."
  ;; In actual implementation:
  ;; auto compfeat = pfcComponentFeat::cast(feat);
  ;; auto constr = compfeat->GetConstraints();
  ;; Iterate through constraints to find matching type and datum

  (declare (ignore feature constraint-type datum-type))
  "")

(defun retrieve-solid-references (manager)
  "Retrieve parent and child solid references from the element tree.
   Assumes two parts with different names."
  (with-slots (tree parent-solid child-solid) manager
    (unless tree
      (return-from retrieve-solid-references nil))

    ;; In actual implementation:
    ;; auto parents = wfeat->GetExternalParents(wfcExternalReferenceType::wfcALL_REF_TYPES);
    ;; Iterate through extrefs to find parent_solid and child_solid

    ;; Placeholder
    (setf parent-solid (null-pointer))
    (setf child-solid (null-pointer))
    t))

(defun get-parent-name (manager)
  "Get the parent link name from the element tree."
  (with-slots (parent-solid) manager
    (unless parent-solid
      (print-to-message-window "Tree or parent solid is null!" :warn)
      (return-from get-parent-name ""))

    ;; In actual implementation:
    ;; return std::string(parent_solid->GetFullName());
    ""))

(defun get-child-name (manager)
  "Get the child link name from the element tree."
  (with-slots (child-solid) manager
    (unless child-solid
      (print-to-message-window "Tree or child solid is null!" :warn)
      (return-from get-child-name ""))

    ;; In actual implementation:
    ;; return std::string(child_solid->GetFullName());
    ""))

(defun retrieve-part-name (manager)
  "Retrieve the part name from the element tree.
   The element tree shows the child name (current part)."
  (with-slots (tree) manager
    (unless tree
      (return-from retrieve-part-name ""))

    ;; In actual implementation:
    ;; elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID, wfcPRO_E_COMPONENT_MODEL));
    ;; element = tree->GetElement(wfcElementPath::Create(elemItems));
    ;; return std::string(element->GetSpecialValueElem()->GetComponentModel()->GetFullName());

    ""))

(defun retrieve-transform (feature)
  "Retrieve the transform from child to parent coordinate system.
   Returns a transform structure."
  (declare (ignore feature))
  ;; In actual implementation:
  ;; elemItems->append(wfcElemPathItem::Create(wfcELEM_PATH_ITEM_TYPE_ID, wfcPRO_E_COMPONENT_INIT_POS));
  ;; element = tree->GetElement(wfcElementPath::Create(elemItems));
  ;; parentCsys_H_childCsys = element->GetValue()->GetTransformValue();
  ;; parentCsys_H_childCsys->Invert();  // Invert to get child_H_parent

  (identity-transform))

(defun retrieve-limits (feature)
  "Retrieve joint limits from the element tree.
   Returns (min . max) in degrees for revolute joints, meters for prismatic."
  (declare (ignore feature))
  ;; In actual implementation:
  ;; Traverse to PRO_E_COMPONENT_JAS_MAX_LIMIT_VAL and PRO_E_COMPONENT_JAS_MIN_LIMIT_VAL

  (cons 0.0d0 360.0d0))  ; Default limits

;;; ============================================================================
;;; Axis extraction
;;; ============================================================================

(defun get-axis-from-part (model-handle axis-name link-frame-name scale)
  "Get axis direction and position from a part model.
   Returns (values success direction position).

   MODEL-HANDLE: The part model
   AXIS-NAME: Name of the axis datum
   LINK-FRAME-NAME: Name of the link frame
   SCALE: Scaling factor vector #(sx sy sz)"
  (when (string= axis-name "")
    (print-to-message-window "getAxisFromPart: Axis name is empty" :warn)
    (return-from get-axis-from-part (values nil (vector 0.0d0 0.0d0 0.0d0)
                                             (vector 0.0d0 0.0d0 0.0d0))))

  ;; List axes in the model
  ;; In actual implementation:
  ;; auto axes_list = modelhdl->ListItems(pfcModelItemType::pfcITEM_AXIS);

  (let ((axes (list-model-axes model-handle)))
    (when (null axes)
      (print-to-message-window (format nil "No axes found in part ~A"
                                       (get-model-name model-handle)) :warn)
      (return-from get-axis-from-part (values nil (vector 0.0d0 0.0d0 0.0d0)
                                               (vector 0.0d0 0.0d0 0.0d0)))))

  ;; Find the axis by name
  (let ((axis (find axis-name axes :test #'string= :key #'car)))
    (unless axis
      (print-to-message-window (format nil "Axis ~A not found" axis-name) :warn)
      (return-from get-axis-from-part (values nil (vector 0.0d0 0.0d0 0.0d0)
                                               (vector 0.0d0 0.0d0 0.0d0)))))

  ;; Extract axis line data
  (multiple-value-bind (success direction mid-point)
      (extract-axis-data axis link-frame-name scale)
    (if success
        (values t direction mid-point)
        (values nil (vector 0.0d0 0.0d0 0.0d0) (vector 0.0d0 0.0d0 0.0d0)))))

(defun list-model-axes (model-handle)
  "List all axes in a model.
   Returns list of (name . handle) pairs."
  ;; Placeholder - in actual implementation would call:
  ;; modelhdl->ListItems(pfcModelItemType::pfcITEM_AXIS)
  (declare (ignore model-handle))
  nil)

(defun extract-axis-data (axis link-frame-name scale)
  "Extract direction vector and mid-point from an axis.
   Returns (values success direction mid-point)."
  ;; In actual implementation:
  ;; auto axis_data = wfcWAxis::cast(axis)->GetAxisData();
  ;; auto axis_line = pfcLineDescriptor::cast(axis_data);
  ;; pstart = axis_line->GetEnd1();
  ;; pend = axis_line->GetEnd2();

  (declare (ignore axis link-frame-name scale))
  ;; Placeholder
  (values nil (vector 0.0d0 0.0d0 0.0d0) (vector 0.0d0 0.0d0 0.0d0)))

;;; ============================================================================
;;; Coordinate system extraction
;;; ============================================================================

(defun get-first-coordinate-system-name (model-handle)
  "Get the first coordinate system name from a model.
   Returns (values success name)."
  ;; In actual implementation:
  ;; auto csys_list = modelhdl->ListItems(pfcModelItemType::pfcITEM_COORD_SYS);

  (let ((csyss (list-model-csys model-handle)))
    (if (and csyss (first csyss))
        (values t (car (first csyss)))
        (progn
          (print-to-message-window (format nil "No coordinate systems in part ~A"
                                           (get-model-name model-handle)) :warn)
          (values nil "")))))

(defun list-model-csys (model-handle)
  "List all coordinate systems in a model.
   Returns list of (name . handle) pairs."
  ;; Placeholder
  (declare (ignore model-handle))
  nil)

(defun get-transform-from-part (model-handle link-frame-name scale)
  "Get transform of a coordinate system from a part.
   Returns (values success transform)."
  ;; In actual implementation:
  ;; Iterate through csys_list to find matching name
  ;; auto trf = csys->GetCoordSys();

  (declare (ignore model-handle link-frame-name scale))
  (values nil (identity-transform)))

(defun get-transform-from-owner-to-link-frame (comp-path model-handle link-frame-name scale)
  "Get transform from owner assembly to link frame.
   Returns (values success transform)."
  ;; csysAsm_H_link = csysAsm_H_csysPart * csysPart_H_link

  (declare (ignore comp-path model-handle link-frame-name scale))
  (values nil (identity-transform)))
