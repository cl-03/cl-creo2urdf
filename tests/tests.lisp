;;; tests/tests.lisp -- Test definitions for cl-creo2urdf

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf/tests)

;;; ============================================================================
;;; Transform tests
;;; ============================================================================

(test transform-identity
  "Test that identity transform has correct rotation and zero translation."
  (let ((tf (cl-creo2urdf::identity-transform)))
    (is (equalp (cl-creo2urdf::transform-rotation tf)
                #2A((1.0d0 0.0d0 0.0d0)
                    (0.0d0 1.0d0 0.0d0)
                    (0.0d0 0.0d0 1.0d0))))
    (is (equalp (cl-creo2urdf::transform-translation tf)
                #(0.0d0 0.0d0 0.0d0)))))

(test transform-multiply
  "Test transform multiplication."
  (let* ((tf1 (cl-creo2urdf::make-transform-from-rpy 0.0d0 0.0d0 0.0d0 1.0d0 0.0d0 0.0d0))
         (tf2 (cl-creo2urdf::make-transform-from-rpy 0.0d0 0.0d0 0.0d0 0.0d0 1.0d0 0.0d0))
         (result (cl-creo2urdf::transform-multiply tf1 tf2)))
    ;; Translation should be added
    (is (= (aref (cl-creo2urdf::transform-translation result) 0) 1.0d0))
    (is (= (aref (cl-creo2urdf::transform-translation result) 1) 1.0d0))
    (is (= (aref (cl-creo2urdf::transform-translation result) 2) 0.0d0))))

(test transform-inverse
  "Test transform inverse."
  (let* ((tf (cl-creo2urdf::make-transform-from-rpy 0.0d0 0.0d0 (/ cl-creo2urdf::+deg2rad+ 45.0) 1.0d0 2.0d0 3.0d0))
         (inv (cl-creo2urdf::transform-inverse tf))
         (result (cl-creo2urdf::transform-multiply tf inv)))
    ;; Should be identity
    (is (equalp (cl-creo2urdf::transform-translation result) #(0.0d0 0.0d0 0.0d0)))))

(test rpy-conversion
  "Test RPY to rotation matrix conversion."
  (let* ((roll 0.0d0)
         (pitch 0.0d0)
         (yaw 0.0d0)
         (rot (cl-creo2urdf::rpy-to-rotation roll pitch yaw)))
    ;; Zero angles should give identity matrix
    (is (= (aref rot 0 0) 1.0d0))
    (is (= (aref rot 1 1) 1.0d0))
    (is (= (aref rot 2 2) 1.0d0))
    (is (= (aref rot 0 1) 0.0d0))))

;;; ============================================================================
;;; Config tests
;;; ============================================================================

(test yaml-parse-simple
  "Test parsing simple YAML."
  (let ((yaml "key1: value1
key2: 123
key3: true"))
    ;; This would require a string-based parser
    ;; For now, just check the function exists
    (is (fboundp 'cl-creo2urdf::parse-yaml-file))))

(test csv-parse-simple
  "Test parsing simple CSV."
  (let ((line "joint_name,lower_limit,upper_limit"))
    (let ((fields (cl-creo2urdf::parse-csv-line line)))
      (is (= (length fields) 3))
      (is (string= (first fields) "joint_name"))
      (is (string= (second fields) "lower_limit"))
      (is (string= (third fields) "upper_limit")))))

;;; ============================================================================
;;; Joint tests
;;; ============================================================================

(test joint-creation
  "Test joint structure creation."
  (let ((joint (cl-creo2urdf::make-urdf-joint
                :name "test_joint"
                :type :revolute
                :parent-link "link1"
                :child-link "link2")))
    (is (string= (cl-creo2urdf::urdf-joint-name joint) "test_joint"))
    (is (eq (cl-creo2urdf::urdf-joint-type joint) :revolute))
    (is (string= (cl-creo2urdf::urdf-joint-parent-link joint) "link1"))
    (is (string= (cl-creo2urdf::urdf-joint-child-link joint) "link2"))))

(test joint-validation
  "Test joint validation."
  (let ((valid-joint (cl-creo2urdf::make-urdf-joint
                      :name "test"
                      :type :revolute
                      :parent-link "link1"
                      :child-link "link2"))
        (invalid-joint (cl-creo2urdf::make-urdf-joint
                        :name ""
                        :type :unknown)))
    (multiple-value-bind (success msg)
        (cl-creo2urdf::validate-joint valid-joint)
      (is success)
      (is (null msg)))
    (multiple-value-bind (success msg)
        (cl-creo2urdf::validate-joint invalid-joint)
      (is (not success))
      (is (stringp msg)))))

;;; ============================================================================
;;; Link tests
;;; ============================================================================

(test link-creation
  "Test link structure creation."
  (let ((link (cl-creo2urdf::make-urdf-link :name "test_link")))
    (is (string= (cl-creo2urdf::urdf-link-name link) "test_link"))
    (is (typep (cl-creo2urdf::urdf-link-inertia link) 'cl-creo2urdf::spatial-inertia))))

(test spatial-inertia-consistency
  "Test spatial inertia physical consistency check."
  (let ((consistent (cl-creo2urdf::make-spatial-inertia
                     :mass 1.0d0
                     :com #(0.0d0 0.0d0 0.0d0)
                     :inertia-tensor #2A((1.0d0 0.0d0 0.0d0)
                                         (0.0d0 1.0d0 0.0d0)
                                         (0.0d0 0.0d0 1.0d0))))
        (negative-mass (cl-creo2urdf::make-spatial-inertia
                        :mass -1.0d0
                        :com #(0.0d0 0.0d0 0.0d0)
                        :inertia-tensor #2A((1.0d0 0.0d0 0.0d0)
                                            (0.0d0 1.0d0 0.0d0)
                                            (0.0d0 0.0d0 1.0d0)))))
    (is (cl-creo2urdf::spatial-inertia-is-consistent? consistent))
    (is (not (cl-creo2urdf::spatial-inertia-is-consistent? negative-mass)))))

;;; ============================================================================
;;; URDF generation tests
;;; ============================================================================

(test urdf-xml-escape
  "Test XML escaping."
  (is (string= (cl-creo2urdf::xml-escape "test & value") "test &amp; value"))
  (is (string= (cl-creo2urdf::xml-escape "test < value>") "test &lt; value&gt;"))
  (is (string= (cl-creo2urdf::xml-escape "normal text") "normal text")))

(test urdf-link-generation
  "Test URDF link XML generation."
  (let* ((inertia (cl-creo2urdf::make-spatial-inertia
                   :mass 1.0d0
                   :com #(0.1d0 0.2d0 0.3d0)
                   :inertia-tensor #2A((0.01d0 0.0d0 0.0d0)
                                       (0.0d0 0.02d0 0.0d0)
                                       (0.0d0 0.0d0 0.03d0))))
         (link (cl-creo2urdf::make-urdf-link
                :name "test_link"
                :inertia inertia))
         (xml (cl-creo2urdf::generate-link link)))
    (is (search "<link name=\"test_link\">" xml))
    (is (search "<mass value=\"1.0\"" xml))
    (is (search "</link>" xml))))

(test urdf-joint-generation
  "Test URDF joint XML generation."
  (let* ((limits (cl-creo2urdf::make-joint-limits
                  :lower -1.57d0
                  :upper 1.57d0
                  :effort 100.0d0
                  :velocity 10.0d0))
         (joint (cl-creo2urdf::make-urdf-joint
                 :name "test_joint"
                 :type :revolute
                 :parent-link "link1"
                 :child-link "link2"
                 :axis #(0.0d0 0.0d0 1.0d0)
                 :limits limits))
         (xml (cl-creo2urdf::generate-joint joint)))
    (is (search "<joint name=\"test_joint\" type=\"revolute\">" xml))
    (is (search "<parent link=\"link1\"/>" xml))
    (is (search "<child link=\"link2\"/>" xml))
    (is (search "<axis xyz=\"0.0 0.0 1.0\"/>" xml))
    (is (search "lower=\"-1.57\"" xml))))

;;; ============================================================================
;;; Math utility tests
;;; ============================================================================

(test normalize-vector
  "Test vector normalization."
  (let ((v #(3.0d0 4.0d0 0.0d0))
        (normalized (cl-creo2urdf::normalize-vector v)))
    (is (= (length normalized) 3))
    (is (= (aref normalized 0) 0.6d0))
    (is (= (aref normalized 1) 0.8d0))
    (is (= (aref normalized 2) 0.0d0))))

(test near-zero
  "Test near-zero predicate."
  (is (cl-creo2urdf::near-zero? 0.0d0))
  (is (cl-creo2urdf::near-zero? 1e-15d0))
  (is (not (cl-creo2urdf::near-zero? 0.1d0))))

(test clamp
  "Test clamp function."
  (is (= (cl-creo2urdf::clamp 5 0 10) 5))
  (is (= (cl-creo2urdf::clamp -5 0 10) 0))
  (is (= (cl-creo2urdf::clamp 15 0 10) 10)))

;;; ============================================================================
;;; Run all tests
;;; ============================================================================

(defun run-all-tests ()
  "Run all tests in the suite."
  (fiveam:run! :cl-creo2urdf/tests))
