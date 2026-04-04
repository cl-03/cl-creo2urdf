# URDF Export Configuration Reference
# URDF 导出配置参考

This document provides a complete reference for all configuration options available in cl-creo2urdf.

本文档提供 cl-creo2urdf 所有配置选项的完整参考。

## YAML Configuration File
## YAML 配置文件

### Basic Options
### 基本选项

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `robotName` | string | `"model"` | Name of the robot in the URDF / URDF 中的机器人名称 |
| `root` | string | auto-detected | Root link name / 根链接名称 |
| `originXYZ` | array[3] | `[0,0,0]` | Position offset of root link (meters) / 根链接位置偏移（米） |
| `originRPY` | array[3] | `[0,0,0]` | Orientation offset of root link (radians) / 根链接姿态偏移（弧度） |

### Rename Options
### 重命名选项

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `rename` | map | `{}` | Mapping from Creo names to URDF names / Creo 名称到 URDF 名称的映射 |

Example / 示例:
```yaml
rename:
  BASE_LINK: base_link
  ARM_LINK_1: arm_link_1
  TOOL_FLANGE: tool_frame
```

### Mesh Export Options
### 网格导出选项

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `exportMeshes` | boolean | `true` | Whether to export mesh files / 是否导出网格文件 |
| `meshFormat` | string | `"stl_binary"` | Mesh format: `stl_binary`, `stl_ascii`, `step` / 网格格式 |
| `meshQuality` | integer | `5` | Mesh quality (1-10, higher = better) / 网格质量（1-10，越高越好） |
| `scale` | array[3] | `[1,1,1]` | Scale factors for X, Y, Z axes / X、Y、Z轴的比例因子 |

### Mass and Inertia Options
### 质量和惯量选项

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `assignedMasses` | map | `{}` | Manually assigned masses per link (kg) / 手动分配每个链接的质量（千克） |
| `assignedInertias` | array | `[]` | Manually assigned inertia tensors / 手动分配的惯量张量 |

Example / 示例:
```yaml
assignedMasses:
  base_link: 5.0
  arm_link: 2.5

assignedInertias:
  - linkName: base_link
    xx: 0.1
    yy: 0.1
    zz: 0.05
  - linkName: arm_link
    xx: 0.05
    yy: 0.02
    zz: 0.03
```

### Frame Export Options
### 坐标系导出选项

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `exportedFrames` | array | `[]` | Additional frames to export / 要导出的额外坐标系 |

Example / 示例:
```yaml
exportedFrames:
  - frameName: SCSYS_TOOL
    frameReferenceLink: arm_link_2
    exportedFrameName: tool_frame
```

### Sensor Options
### 传感器选项

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `sensors` | array | `[]` | Generic sensor configurations / 通用传感器配置 |
| `forceTorqueSensors` | array | `[]` | Force-torque sensor configurations / 力/力矩传感器配置 |

Example / 示例:
```yaml
sensors:
  - linkName: base_link
    frameName: SCSYS_IMU
    sensorName: imu_sensor
    sensorType: accelerometer
    updateRate: 100.0

forceTorqueSensors:
  - jointName: joint1
    linkName: arm_link_1
    frameName: SCSYS_FT1
    sensorName: ft_sensor_1
    directionChildToParent: true
```

### Advanced Options
### 高级选项

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `warningsAreFatal` | boolean | `false` | Exit on warnings / 遇到警告时退出 |
| `urdfNumericalPrecision` | integer | `8` | Decimal places in output / 输出数值的小数位数 |
| `filenameFormat` | string | `"%s"` | Mesh filename format string / 网格文件名格式字符串 |
| `forceLowercase` | boolean | `false` | Force lowercase names / 强制使用小写名称 |
| `stringToRemove` | string | `""` | String to remove from mesh names / 要从网格名称中删除的字符串 |
| `xmlBlobs` | array | `[]` | Custom XML to insert in URDF / 要插入 URDF 的自定义 XML |

## CSV Joint Configuration File

### Column Headers

| Column | Type | Unit | Description |
|--------|------|------|-------------|
| `joint_name` | string | - | Name of the joint / 关节名称 |
| `lower_limit` | float | degrees/meters | Lower position limit / 下位置限制 |
| `upper_limit` | float | degrees/meters | Upper position limit / 上位置限制 |
| `velocity_limit` | float | rad/s or m/s | Maximum velocity / 最大速度 |
| `effort_limit` | float | N*m or N | Maximum effort/force / 最大力矩/力 |
| `damping` | float | - | Damping coefficient / 阻尼系数 |
| `friction` | float | - | Friction coefficient / 摩擦系数 |

### Example CSV / CSV 示例:

```csv
joint_name,lower_limit,upper_limit,velocity_limit,effort_limit,damping,friction
joint1,-180,180,10.0,100.0,0.1,0.05
joint2,-90,90,5.0,50.0,0.05,0.02
gripper_joint,0,45,2.0,20.0,0.02,0.01
```

### Notes on Units
### 单位说明

- **Revolute joints**: Position limits in **degrees**, velocity in **rad/s**
  旋转关节：位置限制使用**度**，速度使用**rad/s**
  
- **Prismatic joints**: Position limits in **meters**, velocity in **m/s**
  移动关节：位置限制使用**米**，速度使用**m/s**
  
- **Effort**: **N*m** for revolute, **N** for prismatic
  力矩：旋转关节使用**N*m**，移动关节使用**N**

## Complete Example
## 完整示例

### config.yaml

```yaml
# Robot identification
robotName: "my_robot_arm"

# Rename Creo names to URDF-friendly names
rename:
  BASE_PLATE: base_link
  LOWER_ARM: link_1
  UPPER_ARM: link_2
  WRIST: wrist_link
  TOOL_FLANGE: tool_link

# Root configuration
root: "base_link"
originXYZ: [0.0, 0.0, 0.0]
originRPY: [0.0, 0.0, 0.0]

# Mesh export settings
exportMeshes: true
meshFormat: "stl_binary"
meshQuality: 7
scale: [0.001, 0.001, 0.001]  # mm to meters

# Assigned masses (kg)
assignedMasses:
  base_link: 10.0
  link_1: 5.0
  link_2: 3.0
  wrist_link: 1.5
  tool_link: 0.5

# Assigned inertias (kg*m^2)
assignedInertias:
  - linkName: base_link
    xx: 0.5
    yy: 0.5
    zz: 0.3
  - linkName: link_1
    xx: 0.1
    yy: 0.05
    zz: 0.08

# Additional frames
exportedFrames:
  - frameName: SCSYS_TOOL
    frameReferenceLink: tool_link
    exportedFrameName: tool_frame
  - frameName: SCSYS_BASE
    frameReferenceLink: base_link
    exportedFrameName: base_frame

# Sensors
sensors:
  - linkName: wrist_link
    frameName: SCSYS_FORCE
    sensorName: wrist_ft_sensor
    sensorType: force_torque
    updateRate: 100.0

# Advanced settings
warningsAreFatal: false
urdfNumericalPrecision: 6
filenameFormat: "%s_mesh"
forceLowercase: true

# Custom XML (e.g., Gazebo plugins)
xmlBlobs:
  - '<gazebo><plugin name="gazebo_ros_control" filename="libgazebo_ros_control.so"><robotNamespace>/robot_arm</robotNamespace></plugin></gazebo>'
```

### joints.csv

```csv
joint_name,lower_limit,upper_limit,velocity_limit,effort_limit,damping,friction
joint1,-180,180,10.0,200.0,0.1,0.05
joint2,-120,120,8.0,150.0,0.08,0.04
joint3,-170,170,12.0,100.0,0.06,0.03
wrist_1,-180,180,15.0,50.0,0.04,0.02
wrist_2,-90,90,15.0,50.0,0.04,0.02
gripper,0,90,5.0,30.0,0.02,0.01
```

## Validation
## 验证

After creating your configuration files, validate them:

创建配置文件后，请验证：

1. **Check YAML syntax** / 检查 YAML 语法:
   ```bash
   python -c "import yaml; yaml.safe_load(open('config.yaml'))"
   ```

2. **Check CSV format**:
   ```bash
   python -c "import csv; list(csv.reader(open('joints.csv')))"
   ```

3. **Test export**:
   ```lisp
   (cl-creo2urdf:run-creo2urdf
     :yaml-file "config.yaml"
     :csv-file "joints.csv"
     :output-path "output/")
   ```

---
Last updated: 2024-04-04
