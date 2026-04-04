# cl-creo2urdf 改进实施报告

本报告记录根据 URDF 规范校核结果实施的全部 7 项改进。

## 改进概览

| 编号 | 改进项 | 优先级 | 状态 | 说明 |
|------|--------|--------|------|------|
| 1 | Creo 约束类型常量 | 高 | ✅ 完成 | 替换硬编码数字 |
| 2 | 强制惯性一致性检查 | 高 | ✅ 完成 | 导出前验证 |
| 3 | Continuous 关节支持 | 中 | ✅ 完成 | 圆柱约束映射 |
| 4 | URDF 验证步骤 | 中 | ✅ 完成 | 导出后验证 |
| 5 | 最佳实践文档 | 中 | ✅ 完成 | 用户指南 |
| 6 | Xacro 输出选项 | 低 | ✅ 完成 | 参数化 URDF |
| 7 | SDF 输出框架 | 低 | ✅ 完成 | Gazebo 原生格式 |

---

## 改进 1：Creo 约束类型常量 ✅

**位置：** `src/utils.lisp`, `src/joint.lisp`

**问题：** 之前使用硬编码数字（21, 12, 14, 5, 16）表示 Creo 约束类型

**改进内容：**

1. 在 `utils.lisp` 中添加常量定义：
```lisp
(defconstant +creo-constraint-pin+ 21
  "Creo Pin constraint (rotation around axis) - maps to URDF revolute joint.")
(defconstant +creo-constraint-slider+ 12
  "Creo Slider constraint (translation along axis) - maps to URDF prismatic joint.")
(defconstant +creo-constraint-ball+ 14
  "Creo Ball constraint (spherical joint) - expands to 3 URDF revolute joints.")
(defconstant +creo-constraint-fixed+ 5
  "Creo Fixed constraint - maps to URDF fixed joint.")
(defconstant +creo-constraint-weld+ 16
  "Creo Weld constraint - maps to URDF fixed joint.")
(defconstant +creo-constraint-cylinder+ 13
  "Creo Cylinder constraint (rotation + translation) - maps to URDF continuous joint.")
```

2. 更新 `joint.lisp` 使用常量：
```lisp
(defun creotype-to-joint-type (creo-constraint-type)
  (case creo-constraint-type
    (+creo-constraint-pin+ :revolute)
    (+creo-constraint-slider+ :prismatic)
    (+creo-constraint-ball+ :spherical)
    (+creo-constraint-cylinder+ :continuous)
    (+creo-constraint-fixed+ :fixed)
    (+creo-constraint-weld+ :fixed)
    (otherwise :fixed)))
```

**好处：**
- 提高代码可读性
- 便于维护
- 减少魔法数字

---

## 改进 2：强制惯性一致性检查 ✅

**位置：** `src/link.lisp`, `src/main.lisp`

**问题：** 虽然有 `spatial-inertia-is-consistent?` 函数，但未在导出流程中强制调用

**改进内容：**

1. 在 `link.lisp` 中添加验证函数：
```lisp
(defun validate-inertia-consistency (link-name spatial-inertia)
  "Validate that a spatial inertia is physically consistent.
   Returns (values success error-message)."
  ;; 检查：
  ;; 1. 质量非负
  ;; 2. 惯性张量对称
  ;; 3. 满足三角形不等式
  ;; 4. 惯性积有效
  ...)

(defun validate-all-inertias (link-info-map assigned-inertias assigned-masses)
  "Validate all link inertias in the assembly."
  ;; 遍历所有链接，验证惯性一致性
  ;; 发现错误时抛出 export-error
  ...)
```

2. 在 `main.lisp` 的导出流程中调用：
```lisp
(defun export-assembly-to-urdf (...)
  ;; 处理装配树
  (process-assembly-tree ...)

  ;; 验证惯性（新增）
  (validate-all-inertias link-info-map assigned-inertias assigned-masses)

  ;; 创建 URDF 链接
  ...)
```

**好处：**
- 防止无效惯性张量导致仿真失败
- 提前发现配置错误
- 符合 ROS URDF 最佳实践

---

## 改进 3：Continuous 关节支持 ✅

**位置：** `src/joint.lisp`, `src/urdf-generator.lisp`

**问题：** 未处理 Creo 圆柱约束到 URDF continuous 关节类型的映射

**改进内容：**

1. 在 `joint.lisp` 中添加映射（见改进 1）

2. `urdf-generator.lisp` 已支持 continuous 类型：
```lisp
(defun generate-joint (joint &optional (precision 8))
  ;; Axis for revolute, prismatic, continuous
  (when (member (urdf-joint-type joint) '(:revolute :prismatic :continuous))
    ...)
```

**CSV 配置示例：**
```csv
joint_name,lower_limit,upper_limit,velocity_limit,effort_limit,damping,friction
continuous_joint,0,0,10.0,50.0,0.01,0.005
```

**好处：**
- 支持轮子等连续旋转关节
- 更符合物理实际
- 避免关节限位问题

---

## 改进 4：URDF 验证步骤 ✅

**位置：** `src/main.lisp`

**问题：** 导出后未验证 URDF 文件有效性

**改进内容：**

1. 添加验证函数：
```lisp
(defun validate-urdf-file (urdf-path)
  "Validate a URDF file using external check_urdf tool or internal validation."
  ;; 尝试使用 ROS check_urdf
  ;; 如果不可用，回退到基本验证
  ...)

(defun validate-urdf-basic (urdf-path)
  "Perform basic URDF validation without external tools."
  ;; 检查：
  ;; 1. 文件存在且可读
  ;; 2. 包含 XML 声明
  ;; 3. 包含 <robot> 根元素
  ;; 4. 包含至少一个 <link>
  ;; 5. 包含惯性元素（警告）
  ...)
```

2. 在导出流程中调用：
```lisp
;; 写入 URDF 文件
(write-urdf-to-file ...)

;; 验证（新增）
(when (validate-urdf-file urdf-file)
  (print-to-message-window "URDF validation passed." :info))
```

**好处：**
- 提前发现 URDF 语法错误
- 与 ROS 工具链集成
- 提高导出可靠性

---

## 改进 5：最佳实践文档 ✅

**位置：** `BEST_PRACTICES.md`（新建）

**内容：**

1. **Creo 装配体设计**
   - 约束类型选择
   - 层次结构建议

2. **坐标系设置**
   - 链接坐标系位置
   - STL 网格原点对齐

3. **质量属性设置**
   - 材料分配
   - 惯量估算公式

4. **关节配置**
   - CSV 文件格式
   - 典型参数参考

5. **故障排除**
   - 常见问题及解决方法
   - 验证清单

**好处：**
- 帮助用户正确使用
- 减少支持问题
- 提高导出质量

---

## 改进 6：Xacro 输出选项 ✅

**位置：** `src/xacro-output.lisp`（新建）, `cl-creo2urdf.asd`, `package.lisp`

**问题：** URDF 不支持参数化和宏，难以重用

**改进内容：**

1. 新建 `xacro-output.lisp` 模块：
```lisp
(defun generate-xacro (model &key (precision 8) (use-properties t))
  "Generate Xacro XML from a model structure."
  ;; 生成 Xacro 格式，支持：
  ;; - xacro:property 属性
  ;; - 数学表达式
  ;; - 宏定义
  ...)
```

2. 添加导出选项：
```lisp
(defstruct export-options
  ...
  (export-xacro nil :type boolean)
  (xacro-use-properties t :type boolean))
```

3. 在导出流程中调用：
```lisp
(when (export-options-export-xacro config)
  (export-to-xacro urdf-model xacro-file ...))
```

**Xacro 示例：**
```xml
<?xml version="1.0"?>
<robot xmlns:xacro="http://www.ros.org/wiki/xacro" name="my_robot">
  <xacro:property name="base_link_mass" value="10.0"/>
  <xacro:property name="base_link_ixx" value="0.5"/>
  
  <link name="base_link">
    <inertial>
      <mass value="${base_link_mass}"/>
      <inertia ixx="${base_link_ixx}" ixy="0" ixz="0"
               iyy="${base_link_iyy}" iyz="0"
               izz="${base_link_izz}"/>
    </inertial>
  </link>
</robot>
```

**好处：**
- 参数化设计
- 代码重用
- 更易维护

---

## 改进 7：SDF 输出框架 ✅

**位置：** `src/sdf-output.lisp`（新建）

**问题：** URDF 功能有限，Gazebo 仿真可能需要 SDF

**改进内容：**

1. 新建 `sdf-output.lisp` 模块：
```lisp
(defun generate-sdf (model &key (precision 8))
  "Generate SDF XML from a model structure."
  ;; 生成 SDF 1.7 格式
  ;; 支持：
  ;; - 多机器人
  ;; - 嵌套模型
  ;; - 更完整的物理参数
  ...)
```

2. 添加导出函数：
```lisp
(defun export-to-sdf (model output-path &key (precision 8))
  "Export URDF model to SDF file."
  ...)
```

**SDF 示例：**
```xml
<?xml version="1.0"?>
<sdf version="1.7">
  <model name="my_robot">
    <link name="base_link">
      <inertial>
        <mass>10.0</mass>
        <pose>0 0 0 0 0 0</pose>
        <inertia>
          <ixx>0.5</ixx>
          <ixy>0</ixy>
          <ixz>0</ixz>
          <iyy>0.5</iyy>
          <iyz>0</iyz>
          <izz>0.3</izz>
        </inertia>
      </inertial>
    </link>
  </model>
</sdf>
```

**注意：** 这是框架实现，完整 SDF 支持需要额外工作。

**好处：**
- Gazebo 原生格式支持
- 更完整的物理仿真
- 支持高级功能

---

## 文件变更总结

### 新增文件（4 个）

1. `src/xacro-output.lisp` - Xacro 输出支持
2. `src/sdf-output.lisp` - SDF 输出框架
3. `BEST_PRACTICES.md` - 最佳实践指南
4. `IMPROVEMENTS_IMPLEMENTATION.md` - 本报告

### 修改文件（7 个）

1. `src/utils.lisp` - 添加 Creo 约束常量
2. `src/joint.lisp` - 使用常量，添加 continuous 支持
3. `src/link.lisp` - 添加惯性验证
4. `src/main.lisp` - 添加 URDF 验证，Xacro/SDF 导出
5. `cl-creo2urdf.asd` - 添加新模块依赖
6. `package.lisp` - 导出新函数
7. `docs/INDEX.md` - 更新文档索引

---

## 测试建议

### 必做测试

1. **惯性验证测试**
   ```lisp
   ;; 配置无效惯量值
   ;; 验证是否报错
   ```

2. **URDF 验证测试**
   ```bash
   check_urdf model.urdf
   ```

3. **Continuous 关节测试**
   ```lisp
   ;; 配置圆柱约束
   ;; 验证输出为 continuous 类型
   ```

4. **Xacro 输出测试**
   ```bash
   xacro model.xacro --inorder
   ```

### 推荐测试

5. **SDF 输出测试**
   ```bash
   gz sdf -p model.sdf
   ```

---

## 版本信息

- **实施日期：** 2026-04-04
- **版本号：** v0.2.0（建议）
- **向后兼容：** 是

---

## 参考来源

1. [ROS URDF 规范](http://wiki.ros.org/urdf/XML)
2. [Xacro 文档](http://wiki.ros.org/xacro)
3. [SDF 规范](http://sdformat.org/)
4. [Gazebo 教程](http://gazebosim.org/tutorials)

---

*报告生成日期：2026-04-04*
