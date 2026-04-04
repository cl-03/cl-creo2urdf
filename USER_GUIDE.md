# cl-creo2urdf 使用指南

本指南详细介绍如何使用 cl-creo2urdf 将 Creo 装配体导出为 URDF 格式。

## 目录

1. [准备工作](#1-准备工作)
2. [Creo 装配体要求](#2-creo 装配体要求)
3. [创建配置文件](#3-创建配置文件)
4. [导出 URDF](#4-导出 urdf)
5. [验证和调试](#5-验证和调试)
6. [ROS 集成](#6-ros 集成)
7. [最佳实践](#7-最佳实践)
8. [常见问题](#8-常见问题)

---

## 1. 准备工作

### 1.1 软件要求

- **Creo Parametric 9.0+** (包含 Toolkit SDK)
- **Visual Studio 2019/2022** (C++ 桌面开发工作负载)
- **CMake 3.15+**
- **Common Lisp** (SBCL 2.1+ 推荐)

### 1.2 安装检查

安装完成后，启动 Creo Parametric，确认 ribbon 中出现 **"cl-creo2urdf"** 标签页。

如果标签页未出现，请检查：
1. `protk.dat` 文件是否在 Creo 安装目录
2. `creo_bridge.dll` 是否在插件 bin 目录
3. 重启 Creo

---

## 2. Creo 装配体要求

### 2.1 约束类型

您的装配体必须使用**机制约束**（而非装配约束）：

| Creo 约束 | URDF 关节类型 | 说明 |
|-----------|---------------|------|
| Pin (销钉) | Revolute (旋转) | 单轴旋转 |
| Slider (滑块) | Prismatic (移动) | 单轴移动 |
| Ball (球) | Spherical (球) | 展开为 3 个旋转关节 |
| Fixed/Weld (固定) | Fixed (固定) | 无自由度 |

### 2.2 坐标系定义

每个链接需要一个坐标系用于 URDF 链接帧：

1. **默认行为**: 使用零件上的第一个坐标系
2. **自定义**: 在 YAML 配置中指定

**建议**: 在每个零件上创建名为 `SCSYS_<LINK_NAME>` 的坐标系，放置在与 URDF 期望的链接原点一致的位置。

### 2.3 质量属性

确保每个零件有正确的质量属性：

1. **自动计算**: Creo 可以根据材料密度计算
2. **手动指定**: 在 YAML 配置中覆盖

---

## 3. 创建配置文件

### 3.1 YAML 配置文件

创建 `config.yaml` 文件，包含以下基本选项：

```yaml
# 机器人名称
robotName: "my_robot"

# 重命名映射 (Creo 名称 → URDF 名称)
rename:
  BASE_PLATE: base_link
  LOWER_ARM: link_1
  UPPER_ARM: link_2

# 根链接
root: "base_link"

# 单位转换 (mm → m)
scale: [0.001, 0.001, 0.001]

# 网格导出
exportMeshes: true
meshFormat: "stl_binary"
meshQuality: 5

# 质量分配 (kg)
assignedMasses:
  base_link: 10.0
  link_1: 5.0
  link_2: 3.0

# 惯量分配 (kg*m^2)
assignedInertias:
  - linkName: base_link
    xx: 0.5
    yy: 0.5
    zz: 0.3
  - linkName: link_1
    xx: 0.1
    yy: 0.05
    zz: 0.08
```

### 3.2 CSV 关节配置文件

创建 `joints.csv` 文件：

```csv
joint_name,lower_limit,upper_limit,velocity_limit,effort_limit,damping,friction
joint1,-180,180,10.0,100.0,0.1,0.05
joint2,-90,90,5.0,50.0,0.05,0.02
joint3,-170,170,12.0,80.0,0.06,0.03
```

**单位说明**:
- **旋转关节**: 位置限制用**度**, 速度用**rad/s**, 力矩用**N*m**
- **移动关节**: 位置限制用**米**, 速度用**m/s**, 力用**N**

### 3.3 配置检查清单

- [ ] `robotName` 已设置
- [ ] `rename` 映射包含所有链接
- [ ] `root` 指定正确的基座链接
- [ ] `scale` 设置为 `[0.001, 0.001, 0.001]` (mm→m)
- [ ] 所有关节在 CSV 中有条目
- [ ] 关节限制和动力学参数合理

---

## 4. 导出 URDF

### 4.1 从 Creo UI 导出

1. **打开装配体** in Creo
2. **点击 "cl-creo2urdf" 标签页**
3. **点击 "Export URDF" 按钮**
4. **选择配置文件**:
   - `config.yaml`
   - `joints.csv`
5. **选择输出目录**
6. **等待导出完成**

### 4.2 从 Lisp REPL 导出

```lisp
(asdf:load-system :cl-creo2urdf)

(cl-creo2urdf:run-creo2urdf
  :yaml-file "path/to/config.yaml"
  :csv-file "path/to/joints.csv"
  :output-path "path/to/output/")
```

### 4.3 批处理模式

```batch
sbcl --load "export-script.lisp" ^
     --eval "(cl-creo2urdf:run-creo2urdf :yaml-file \"config.yaml\" :csv-file \"joints.csv\" :output-path \"output/\")" ^
     --quit
```

### 4.4 输出文件

导出后，输出目录包含：

- `model.urdf` - URDF 文件
- `meshes/` - STL 网格文件目录
  - `base_link_mesh.stl`
  - `link_1_mesh.stl`
  - `link_2_mesh.stl`

---

## 5. 验证和调试

### 5.1 验证 URDF

使用 ROS 工具验证 URDF 语法：

```bash
# 检查 URDF 有效性
check_urdf model.urdf

# 在 RViz 中查看
roslaunch urdf_tutorial display.launch model:=model.urdf
```

### 5.2 常见错误

| 错误 | 原因 | 解决方法 |
|------|------|----------|
| "Joint type not supported" | 使用了不支持的约束类型 | 改用 Pin/Slider/Ball/Fixed |
| "No active Creo model" | 未打开装配体 | 打开装配体后重试 |
| "Failed to load Creo Bridge" | DLL 未找到 | 检查 PATH 或重新安装 |
| "Mesh export failed" | 网格导出失败 | 检查零件是否有有效几何 |

### 5.3 调试模式

启用详细日志：

```lisp
(setf cl-creo2urdf:*log-level* :debug)
```

查看日志输出，定位问题。

---

## 6. ROS 集成

### 6.1 在 ROS 中使用

1. **复制 URDF 到 ROS 包**:
   ```bash
   cp model.urdf ~/catkin_ws/src/my_robot_description/urdf/
   cp -r meshes ~/catkin_ws/src/my_robot_description/meshes/
   ```

2. **创建 launch 文件**:
   ```xml
   <launch>
     <param name="robot_description" textfile="$(find my_robot_description)/urdf/model.urdf"/>
     <node name="joint_state_publisher" pkg="joint_state_publisher" type="joint_state_publisher"/>
     <node name="robot_state_publisher" pkg="robot_state_publisher" type="robot_state_publisher"/>
     <node name="rviz" pkg="rviz" type="rviz" args="-d $(find my_robot_description)/urdf.rviz"/>
   </launch>
   ```

3. **运行**:
   ```bash
   roslaunch my_robot_description display.launch
   ```

### 6.2 添加 Gazebo 支持

在 YAML 配置中添加 `xmlBlobs`:

```yaml
xmlBlobs:
  - '<gazebo>
       <plugin name="gazebo_ros_control" filename="libgazebo_ros_control.so">
         <robotNamespace>/my_robot</robotNamespace>
       </plugin>
     </gazebo>'
  - '<transmission name="tran1">
       <type>transmission_interface/SimpleTransmission</type>
       <joint name="joint1">
         <hardwareInterface>hardware_interface/EffortJointInterface</hardwareInterface>
       </joint>
       <actuator name="motor1">
         <mechanicalReduction>1</mechanicalReduction>
       </actuator>
     </transmission>'
```

---

## 7. 最佳实践

### 7.1 Creo 装配体设计

1. **使用子装配**: 将复杂机构分解为子装配
2. **命名规范**: 使用一致的命名约定
3. **约束简化**: 尽量使用简单的约束类型
4. **坐标系位置**: 将坐标系放在关节轴线上

### 7.2 配置管理

1. **版本控制**: 将 YAML/CSV 文件纳入版本控制
2. **参数化**: 使用模板生成配置
3. **文档化**: 在配置文件中添加注释

### 7.3 质量属性

1. **验证质量**: 在 Creo 中检查质量属性
2. **简化惯量**: 对于复杂零件，使用简化的惯量值
3. **单位一致**: 确保所有单位转换正确

### 7.4 网格优化

1. **质量级别**: 根据用途选择合适质量 (仿真用低质量，可视化用高质量)
2. **简化碰撞**: 使用简化的碰撞几何体提高仿真性能
3. **文件组织**: 合理组织网格文件目录

---

## 8. 常见问题

### Q1: 为什么我的关节类型不被支持？

**A**: cl-creo2urdf 仅支持 Pin、Slider、Ball、Fixed 四种约束类型。如果您的装配体使用了其他约束（如 Cylinder、Planar 等），需要重新设计约束方案。

### Q2: 导出的 URDF 在 RViz 中显示不正确？

**A**: 检查以下几点：
1. 坐标系定义是否正确
2. 比例因子是否设置为 0.001
3. 网格文件路径是否正确
4. 使用 `check_urdf` 验证 URDF 语法

### Q3: 如何添加传感器？

**A**: 在 YAML 配置中添加 `sensors` 部分：

```yaml
sensors:
  - linkName: base_link
    frameName: SCSYS_IMU
    sensorName: imu_sensor
    sensorType: accelerometer
    updateRate: 100.0
```

### Q4: 如何处理连续旋转关节？

**A**: 在 CSV 中设置合理的限制（如 -180 到 180），然后在 URDF 中手动将关节类型改为 `continuous`，或使用 XML blob 覆盖。

### Q5: 批量导出多个装配体？

**A**: 使用批处理模式，编写脚本循环调用：

```lisp
(dolist (assembly '("robot1.asm" "robot2.asm"))
  (cl-creo2urdf:run-creo2urdf
    :assembly-file assembly
    :yaml-file "config.yaml"
    :csv-file "joints.csv"
    :output-path (format nil "output/~A/" assembly)))
```

---

## 附录

### A. 配置文件完整示例

参见 `config/example-config.yaml` 和 `config/example-joints.csv`

### B. URDF 输出示例

参见 `config/example-output.urdf`

### C. 相关文档

- [CONFIG_REFERENCE.md](CONFIG_REFERENCE.md) - 配置参考
- [API_REFERENCE.md](API_REFERENCE.md) - API 文档
- [QUICKSTART.md](QUICKSTART.md) - 快速入门

---

最后更新：2026-04-04
