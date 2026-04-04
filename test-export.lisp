;;; test-export.lisp -- Test cl-creo2urdf export functionality
;;;
;;; 此脚本测试 cl-creo2urdf 的核心功能
;;; 由于实际导出需要 Creo 环境，此脚本主要测试：
;;; 1. 系统加载
;;; 2. YAML 配置解析
;;; 3. CSV 关节数据解析
;;; 4. URDF 生成功能（无需 Creo）

;; 加载 Quicklisp
(let ((quicklisp-init (merge-pathnames "quicklisp/setup.lisp"
                                       (user-homedir-pathname))))
  (when (probe-file quicklisp-init)
    (load quicklisp-init)))

;; 加载依赖
(ql:quickload :cffi :silent t)
(ql:quickload :trivial-features :silent t)
(ql:quickload :uiop :silent t)

;; 获取项目根目录
(defparameter *cl-creo2urdf-root*
  (directory-namestring *load-truename*))

(format t "~%================================================~%")
(format t "cl-creo2urdf 测试脚本~%")
(format t "================================================~%")

;; 加载系统
(format t "~%[1/6] 加载 cl-creo2urdf 系统...~%")
(load (merge-pathnames "package.lisp" *cl-creo2urdf-root*))
(dolist (src '("src/utils.lisp"
               "src/transform.lisp"
               "src/creo-ffi.lisp"
               "src/element-tree.lisp"
               "src/joint.lisp"
               "src/link.lisp"
               "src/sensors.lisp"
               "src/mesh-export.lisp"
               "src/config.lisp"
               "src/urdf-generator.lisp"
               "src/xacro-output.lisp"
               "src/sdf-output.lisp"
               "src/main.lisp"))
  (load (merge-pathnames src *cl-creo2urdf-root*)))

(format t "系统加载成功！~%")

;; 创建测试配置文件
(format t "~%[2/6] 创建测试配置文件...~%")
(let ((test-yaml (merge-pathnames "test-config.yaml" *cl-creo2urdf-root*))
      (test-csv (merge-pathnames "test-joints.csv" *cl-creo2urdf-root*)))

  ;; 写入测试 YAML
  (with-open-file (out test-yaml :direction :output :if-exists :supersede)
    (format out "# Test configuration for cl-creo2urdf~%")
    (format out "robotName: \"test_robot\"~%")
    (format out "exportMeshes: false~%")
    (format out "meshFormat: \"stl_binary\"~%")
    (format out "scale: [0.001, 0.001, 0.001]~%")
    (format out "warningsAreFatal: false~%")
    (format out "urdfNumericalPrecision: 8~%")
    (format out "assignedMasses:~%")
    (format out "  base_link: 1.0~%")
    (format out "  link1: 0.5~%")
    (format out "  link2: 0.3~%")
    (format out "assignedInertias:~%")
    (format out "  - linkName: base_link~%")
    (format out "    xx: 0.01~%")
    (format out "    yy: 0.02~%")
    (format out "    zz: 0.015~%")
    (format out "  - linkName: link1~%")
    (format out "    xx: 0.005~%")
    (format out "    yy: 0.008~%")
    (format out "    zz: 0.006~%"))

  (format t "测试 YAML 配置已创建：~A~%" test-yaml)

  ;; 写入测试 CSV
  (with-open-file (out test-csv :direction :output :if-exists :supersede)
    (format out "joint_name,joint_type,min_limit,max_limit,effort,velocity~%")
    (format out "joint1,revolute,-3.14159,3.14159,100,10~%")
    (format out "joint2,revolute,-1.5708,1.5708,50,5~%")
    (format out "joint3,prismatic,0,0.5,200,2~%"))

  (format t "测试 CSV 关节数据已创建：~A~%" test-csv))

;; 测试 YAML 解析
(format t "~%[3/6] 测试 YAML 解析器...~%")
(let ((config (cl-creo2urdf::parse-yaml-file
               (merge-pathnames "test-config.yaml" *cl-creo2urdf-root*))))
  (format t "YAML 解析成功！~%")
  (format t "  机器人名称：~A~%" (gethash "robotName" config))
  (format t "  导出网格：~A~%" (gethash "exportMeshes" config))
  (format t "  比例因子：~A~%" (gethash "scale" config)))

;; 测试 CSV 解析
(format t "~%[4/6] 测试 CSV 解析器...~%")
(let ((csv-data (cl-creo2urdf::parse-csv-file
                 (merge-pathnames "test-joints.csv" *cl-creo2urdf-root*))))
  (format t "CSV 解析成功！~%")
  (format t "  关节数量：~A~%" (length (cl-creo2urdf::hash-table-keys csv-data)))
  (maphash (lambda (key value)
             (format t "  - ~A: ~A~%" key value))
           csv-data))

;; 测试 URDF 生成功能
(format t "~%[5/6] 测试 URDF 生成功能...~%")

;; 创建一个简单的测试模型（带几何体）
(let* ((model (cl-creo2urdf::make-urdf-model :name "test_robot"))
       ;; 创建 base_link，添加 box 几何体
       (base-link (cl-creo2urdf::make-urdf-link
                   :name "base_link"
                   :inertia (cl-creo2urdf::make-spatial-inertia
                             :mass 1.0d0
                             :com (make-array 3 :element-type 'double-float :initial-contents '(0.0d0 0.0d0 0.0d0))
                             :inertia-tensor (make-array '(3 3) :element-type 'double-float
                                                         :initial-contents '((0.01d0 0.0d0 0.0d0)
                                                                             (0.0d0 0.02d0 0.0d0)
                                                                             (0.0d0 0.0d0 0.015d0))))
                   :visuals (list
                             (cl-creo2urdf::make-visual-geometry
                              :origin (cl-creo2urdf::identity-transform)
                              :primitive (cl-creo2urdf::make-primitive-geometry
                                          :type :box
                                          :size (make-array 3 :element-type 'double-float
                                                            :initial-contents '(0.1d0 0.1d0 0.1d0)))))))
       ;; 创建 link1，添加 cylinder 几何体
       (link1 (cl-creo2urdf::make-urdf-link
               :name "link1"
               :inertia (cl-creo2urdf::make-spatial-inertia
                         :mass 0.5d0
                         :com (make-array 3 :element-type 'double-float :initial-contents '(0.0d0 0.0d0 0.1d0))
                         :inertia-tensor (make-array '(3 3) :element-type 'double-float
                                                     :initial-contents '((0.005d0 0.0d0 0.0d0)
                                                                         (0.0d0 0.008d0 0.0d0)
                                                                         (0.0d0 0.0d0 0.006d0))))
               :visuals (list
                         (cl-creo2urdf::make-visual-geometry
                          :origin (cl-creo2urdf::identity-transform)
                          :primitive (cl-creo2urdf::make-primitive-geometry
                                      :type :cylinder
                                      :radius 0.05d0
                                      :length 0.2d0)))))
       (joint1 (cl-creo2urdf::make-urdf-joint
                :name "joint1"
                :type :revolute
                :parent-link "base_link"
                :child-link "link1"
                :origin (cl-creo2urdf::identity-transform)
                :axis (make-array 3 :element-type 'double-float :initial-contents '(1.0d0 0.0d0 0.0d0))
                :limits (cl-creo2urdf::make-joint-limits
                         :lower -3.14159d0
                         :upper 3.14159d0
                         :effort 100.0d0
                         :velocity 10.0d0))))

  ;; 添加链接和关节到模型
  (setf (gethash "base_link" (cl-creo2urdf::urdf-model-links model)) base-link)
  (setf (gethash "link1" (cl-creo2urdf::urdf-model-links model)) link1)
  (setf (gethash "joint1" (cl-creo2urdf::urdf-model-joints model)) joint1)

  ;; 生成 URDF
  (let ((urdf-output (cl-creo2urdf::generate-urdf model :precision 6)))
    (format t "URDF 生成成功！~%")

    ;; 写入文件
    (let ((output-dir (merge-pathnames "test-output/" *cl-creo2urdf-root*)))
      (ensure-directories-exist output-dir)
      (with-open-file (out (merge-pathnames "test_robot.urdf" output-dir)
                           :direction :output :if-exists :supersede)
        (format out "~A" urdf-output))
      (format t "URDF 文件已写入：~A~%" (merge-pathnames "test_robot.urdf" output-dir)))

    ;; 显示生成的 URDF 内容
    (format t "~%生成的 URDF 内容：~%")
    (format t "---~%")
    ;; 只显示前 50 行
    (let ((line-count 0))
      (with-input-from-string (s urdf-output)
        (loop for line = (read-line s nil nil)
              while (and line (< line-count 50))
              do (progn
                   (format t "~A~%" line)
                   (incf line-count))))
      (when (> (length urdf-output) 1000)
        (format t "... (内容过长，已截断)~%")))
    (format t "---~%")))

;; 测试 Xacro 生成
(format t "~%[6/6] 测试 Xacro 生成功能...~%")
(let* ((model (cl-creo2urdf::make-urdf-model :name "test_robot"))
       (base-link (cl-creo2urdf::make-urdf-link
                   :name "base_link"
                   :inertia (cl-creo2urdf::make-spatial-inertia
                             :mass 1.0d0))))
  (setf (gethash "base_link" (cl-creo2urdf::urdf-model-links model)) base-link)

  (let ((xacro-output (cl-creo2urdf::generate-xacro model :precision 6 :use-properties t)))
    (format t "Xacro 生成成功！~%")

    ;; 写入文件
    (let ((output-dir (merge-pathnames "test-output/" *cl-creo2urdf-root*)))
      (ensure-directories-exist output-dir)
      (with-open-file (out (merge-pathnames "test_robot.xacro" output-dir)
                           :direction :output :if-exists :supersede)
        (format out "~A" xacro-output))
      (format t "Xacro 文件已写入：~A~%" (merge-pathnames "test_robot.xacro" output-dir)))))

(format t "~%================================================~%")
(format t "所有测试完成！~%")
(format t "~%生成的文件位于：~A~%" (merge-pathnames "test-output/" *cl-creo2urdf-root*))
(format t "================================================~%")

;;; 注意：实际 Creo 环境中的使用方式
(format t "~%要在 Creo 中运行实际导出，请：~%")
(format t "1. 在 Creo 中打开装配体~%")
(format t "2. 确保已配置 Creo Bridge 库路径~%")
(format t "3. 运行：(cl-creo2urdf:run-creo2urdf :yaml-file \"path/to/config.yaml\" :csv-file \"path/to/joints.csv\" :output-path \"output/\")~%")
(format t "~%")
