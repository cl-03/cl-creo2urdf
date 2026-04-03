;;; src/sensors.lisp -- Sensor handling and configuration

;;; Copyright (C) 2024  Author
;;; Licensed under BSD-3-Clause

(in-package #:cl-creo2urdf)

;;; ============================================================================
;;; Sensor structures
;;; ============================================================================

(defstruct sensor-info
  "Sensor information for URDF export."
  (sensor-name "" :type string)
  (frame-name "" :type string)
  (link-name "" :type string)
  (exported-frame-name "" :type string)
  (transform (identity-transform) :type transform)
  (export-frame-in-urdf nil :type boolean)
  (type :none :type symbol)
  (update-rate 100.0d0 :type double-float)
  (xml-blobs nil :type list))

(defstruct ft-sensor-info
  "Force-Torque sensor information."
  (direction-child-to-parent t :type boolean)
  (frame "sensor" :type string)
  (sensor-name "" :type string)
  (frame-name "" :type string)
  (link-name "" :type string)
  (exported-frame-name "" :type string)
  (parent-link-h-sensor (identity-transform) :type transform)
  (child-link-h-sensor (identity-transform) :type transform)
  (export-frame-in-urdf nil :type boolean)
  (xml-blobs nil :type list))

(defstruct sensorizer
  "Manages sensor configuration and export."
  (sensors nil :type list)
  (ft-sensors (make-hash-table :test 'equal) :type hash-table))

;;; ============================================================================
;;; Sensor configuration parsing
;;; ============================================================================

(defun read-sensors-from-config (sensorizer config)
  "Read sensor configuration from YAML config."
  ;; Read generic sensors
  (when (export-config-sensors config)
    (dolist (sensor-config (export-config-sensors config))
      (let ((sensor (make-sensor-info)))
        (setf (sensor-info-link-name sensor)
              (gethash "linkName" sensor-config))
        (setf (sensor-info-frame-name sensor)
              (or (gethash "frameName" sensor-config) ""))
        (setf (sensor-info-sensor-name sensor)
              (or (gethash "sensorName" sensor-config)
                  (format nil "~A_~A"
                          (sensor-info-link-name sensor)
                          (sensor-info-frame-name sensor))))
        (setf (sensor-info-exported-frame-name sensor)
              (or (gethash "exportedFrameName" sensor-config)
                  (sensor-info-sensor-name sensor)))
        (setf (sensor-info-export-frame-in-urdf sensor)
              (or (gethash "exportFrameInURDF" sensor-config) nil))
        (setf (sensor-info-type sensor)
              (string-to-sensor-type (gethash "sensorType" sensor-config)))
        (setf (sensor-info-update-rate sensor)
              (or (gethash "updateRate" sensor-config) 100.0d0))

        (push sensor (sensorizer-sensors sensorizer))))))

(defun read-ft-sensors-from-config (sensorizer config)
  "Read force-torque sensor configuration from YAML config."
  (when (export-config-force-torque-sensors config)
    (dolist (ft-config (export-config-force-torque-sensors config))
      (let ((ft-sensor (make-ft-sensor-info)))
        (setf (ft-sensor-info-sensor-name ft-sensor)
              (or (gethash "sensorName" ft-config)
                  (gethash "jointName" ft-config)))
        (setf (ft-sensor-info-link-name ft-sensor)
              (gethash "linkName" ft-config))
        (setf (ft-sensor-info-frame-name ft-sensor)
              (gethash "frameName" ft-config))
        (setf (ft-sensor-info-exported-frame-name ft-sensor)
              (or (gethash "exportedFrameName" ft-config)
                  (ft-sensor-info-sensor-name ft-sensor)))
        (setf (ft-sensor-info-export-frame-in-urdf ft-sensor)
              (or (gethash "exportFrameInURDF" ft-config) nil))
        (setf (ft-sensor-info-direction-child-to-parent ft-sensor)
              (or (gethash "directionChildToParent" ft-config) t))
        (setf (ft-sensor-info-frame ft-sensor)
              (or (gethash "frame" ft-config) "sensor"))

        (setf (gethash (ft-sensor-info-sensor-name ft-sensor)
                       (sensorizer-ft-sensors sensorizer))
              ft-sensor))))))

(defun string-to-sensor-type (str)
  "Convert sensor type string to symbol."
  (case (intern (string-upcase str) :keyword)
    (:ACCELEROMETER :accelerometer)
    (:GYROSCOPE :gyroscope)
    (:CAMERA :camera)
    (:DEPTH :depth)
    (:RAY :ray)
    (:RGBD-CAMERA :rgbd-camera)
    (otherwise :none)))

;;; ============================================================================
;;; Transform assignment
;;; ============================================================================

(defun assign-transform-to-sensors (sensorizer exported-frame-info-map link-info-map scale)
  "Assign transforms to sensors based on exported frames and link info."
  (dolist (sensor (sensorizer-sensors sensorizer))
    (let* ((link-name (sensor-info-link-name sensor))
           (frame-name (sensor-info-frame-name sensor))
           (link-info (gethash link-name link-info-map)))

      (when link-info
        ;; Get transform from link frame to sensor frame
        (let ((link-frame-h-sensor
               (get-frame-transform frame-name link-info scale)))
          (setf (sensor-info-transform sensor) link-frame-h-sensor)))))))

(defun assign-transform-to-ft-sensor (sensorizer exported-frame-info-map link-info-map joint-info-map scale)
  "Assign transforms to FT sensors."
  (maphash (lambda (joint-name ft-sensor)
             (let* ((joint-info (gethash joint-name joint-info-map))
                    (parent-link (joint-info-parent-link-name joint-info))
                    (child-link (joint-info-child-link-name joint-info))
                    (parent-link-info (gethash parent-link link-info-map))
                    (child-link-info (gethash child-link link-info-map)))

               (when (and parent-link-info child-link-info)
                 ;; Compute sensor transforms
                 (setf (ft-sensor-info-parent-link-h-sensor ft-sensor)
                       (identity-transform))  ; Default: sensor at parent link frame
                 (setf (ft-sensor-info-child-link-h-sensor ft-sensor)
                       (identity-transform)))))
           (sensorizer-ft-sensors sensorizer))))

(defun get-frame-transform (frame-name link-info scale)
  "Get transform from link frame to additional frame."
  ;; In actual implementation, this would look up the frame in exported-frame-info-map
  (declare (ignore frame-name link-info scale))
  (identity-transform))

;;; ============================================================================
;;; XML blob generation
;;; ============================================================================

(defun build-sensor-xml-blobs (sensorizer)
  "Build XML blobs for sensors."
  (let ((blobs nil))
    (dolist (sensor (sensorizer-sensors sensorizer))
      (let ((blob (generate-sensor-xml-blob sensor)))
        (when blob
          (push blob blobs))))
    blobs))

(defun build-ft-sensor-xml-blobs (sensorizer)
  "Build XML blobs for FT sensors."
  (let ((blobs nil))
    (maphash (lambda (joint-name ft-sensor)
               (let ((blob (generate-ft-sensor-xml-blob ft-sensor joint-name)))
                 (when blob
                   (push blob blobs))))
             (sensorizer-ft-sensors sensorizer))
    blobs))

(defun generate-sensor-xml-blob (sensor)
  "Generate XML blob for a sensor."
  (with-output-to-string (s)
    (format s "<sensor name=\"~A\" type=\"~A\">"
            (xml-escape (sensor-info-sensor-name sensor))
            (sensor-type-to-string (sensor-info-type sensor)))
    (format s "<parent link=\"~A\"/>" (xml-escape (sensor-info-link-name sensor)))
    (format s "</sensor>")))

(defun generate-ft-sensor-xml-blob (ft-sensor joint-name)
  "Generate Gazebo XML blob for FT sensor."
  (with-output-to-string (s)
    (format s "<gazebo reference=\"~A\">" (xml-escape joint-name))
    (format s "<sensor name=\"~A\" type=\"force_torque\">"
            (xml-escape (ft-sensor-info-sensor-name ft-sensor)))
    (format s "<force_torque>")
    (format s "<frame>~A</frame>" (ft-sensor-info-frame ft-sensor))
    (format s "</force_torque>")
    (format s "</sensor>")
    (format s "</gazebo>")))

;;; ============================================================================
;;; Sensor output
;;; ============================================================================

(defun sensor-to-string (sensor)
  "Convert sensor to string for debugging."
  (format nil "Sensor: ~A (type: ~A, link: ~A, frame: ~A)"
          (sensor-info-sensor-name sensor)
          (sensor-info-type sensor)
          (sensor-info-link-name sensor)
          (sensor-info-frame-name sensor)))
