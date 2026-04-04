# cl-creo2urdf 最佳实践指南

本指南总结使用 cl-creo2urdf 导出 Creo 装配体到 URDF 格式的最佳实践。

## 目录

1. [Creo 装配体设计](#1-creo 装配体设计)
2. [坐标系设置](#2-坐标系设置)
3. [质量属性设置](#3-质量属性设置)
4. [关节配置](#4-关节配置)
5. [网格导出](#5-网格导出)
6. [故障排除](#6-故障排除)

---

## 1. Creo 装配体设计

### 1.1 使用机制约束

**必须使用机制约束**（而非装配约束）：

| Creo 约束 | URDF 关节 | 说明 |
|-----------|----------|------|
| Pin（销钉） | Revolute（旋转） | 单轴旋转，可设置限位 |
| Slider（滑块） | Prismatic（移动） | 单轴移动，可设置限位 |
| Cylinder（圆柱） | Continuous（连续旋转） | 无限旋转关节 |
| Ball（球） | Spherical（球） | 展开为 3 个旋转关节 |
| Fixed/Weld（固定） | Fixed（固定） | 无自由度 |

**避免使用的约束**：
- Planar（平面）- URDF 不直接支持
- Point on Line（点在线）- URDF 不支持

### 1.2 装配层次结构

```
正确的层次结构示例：
base_link (固定基座)
  └── joint1 (Pin)
      └── link_1
          └── joint2 (Pin)
              └── link_2
                  └── joint3 (Ball)
                      └── link_3
```

**建议**：
- 从固定基座开始构建
- 每个活动链接只有一个父链接
- 避免闭环链（URDF 不支持）

---

## 2. 坐标系设置

### 2.1 链接坐标系位置

**关键原则：链接坐标系应位于关节轴线上**

```
正确做法：
- 旋转关节：原点在旋转轴线上
- 移动关节：原点在移动轴线上
- 固定链接：原点在子关节轴线上

错误做法：
- 坐标系位于零件几何中心但偏离关节轴线
- 各零件坐标系方向不一致
```

### 2.2 在 Creo 中设置坐标系

1. **为每个零件创建坐标系**
   - 名称建议：`SCSYS_<LINK_NAME>`
   - 位置：关节轴线上
   - Z 轴：旋转/移动方向

2. **坐标系对齐**
   - 对于旋转关节：Z 轴沿旋转轴线
   - 对于移动关节：Z 轴沿移动方向
   - 使用右手定则确定 X、Y 轴

### 2.3 STL 网格原点

**常见问题**：STL 网格原点"到处都是"

**解决方案**：
- 在导出前，确保零件的坐标系位于关节轴线
- 网格导出时会使用零件坐标系作为原点
- 这样 RViz/Gazebo 中的可视化才会正确

---

## 3. 质量属性设置

### 3.1 材料分配

**必须确保每个零件有正确的材料**：

1. 在 Creo 中为零件分配材料
2. 材料密度应正确（如钢：7850 kg/m³，铝：2700 kg/m³）
3. 检查质量属性：工具 → 质量属性

### 3.2 验证质量属性

在 Creo 中检查：
```
工具 → 质量属性 → 计算

应检查：
- 质量是否为正值（不应为 0）
- 重心位置是否合理
- 惯性张量是否满足三角形不等式
```

### 3.3 手动覆盖质量属性

如果自动计算的质量属性不正确，可在 YAML 中手动指定：

```yaml
# 手动分配质量（kg）
assignedMasses:
  base_link: 10.0
  link_1: 5.0
  link_2: 3.0

# 手动分配惯量（kg*m^2）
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

### 3.4 惯性张量验证

惯性张量必须满足**三角形不等式**：
```
Ixx ≤ Iyy + Izz
Iyy ≤ Ixx + Izz
Izz ≤ Ixx + Iyy
```

cl-creo2urdf 会在导出前自动验证，如果检测到无效惯性会报错。

---

## 4. 关节配置

### 4.1 CSV 文件格式

```csv
joint_name,lower_limit,upper_limit,velocity_limit,effort_limit,damping,friction
joint1,-180,180,10.0,100.0,0.1,0.05
joint2,-90,90,5.0,50.0,0.05,0.02
```

### 4.2 单位说明

| 参数 | 旋转关节 | 移动关节 |
|------|----------|----------|
| 位置限制 | 度 (degrees) | 米 (meters) |
| 速度限制 | rad/s | m/s |
| 力矩限制 | N·m | N |

### 4.3 典型关节参数参考

**小型机械臂（如 UR3）**：
```csv
joint_name,lower_limit,upper_limit,velocity_limit,effort_limit,damping,friction
base_joint,-180,180,3.14,100.0,0.1,0.05
shoulder_joint,-90,90,3.14,150.0,0.1,0.05
elbow_joint,-170,170,3.14,80.0,0.08,0.04
```

**移动平台**：
```csv
joint_name,lower_limit,upper_limit,velocity_limit,effort_limit,damping,friction
left_wheel,0,0,10.0,50.0,0.01,0.005
right_wheel,0,0,10.0,50.0,0.01,0.005
```

### 4.4 连续旋转关节

对于轮子等连续旋转关节：
- 在 CSV 中设置位置为 0 到 0（会被识别为 continuous）
- 或在 YAML 中指定关节类型为 continuous

---

## 5. 网格导出

### 5.1 网格质量选择

| 用途 | 质量级别 | 文件大小 | 建议 |
|------|----------|----------|------|
| 仿真 | 3-5 | 小 | Gazebo 实时仿真 |
| 可视化 | 6-8 | 中 | RViz 可视化 |
| 渲染 | 9-10 | 大 | 高质量渲染 |

### 5.2 网格格式

- **STL 二进制**（推荐）：文件小，加载快
- **STL ASCII**：文件大，可用于调试
- **STEP**：用于 CAD 数据交换

### 5.3 简化碰撞几何体

为提高仿真性能，可定义简化的碰撞体：

```yaml
assignedCollisionGeometry:
  link_1:
    shape: cylinder
    radius: 0.1
    length: 0.5
    origin: [0, 0, 0.25, 0, 0, 0]
  
  link_2:
    shape: box
    size: [0.2, 0.1, 0.1]
    origin: [0, 0, 0.2, 0, 0, 0]
```

---

## 6. 故障排除

### 6.1 常见问题

**问题 1：导出后 URDF 在 RViz 中显示不正确**

可能原因：
- 坐标系未对齐到关节轴线
- 网格原点偏移

解决方法：
1. 在 Creo 中检查坐标系位置
2. 确保坐标系位于关节轴线上
3. 重新导出网格

---

**问题 2：惯性张量验证失败**

可能原因：
- 手动输入的惯量值不满足三角形不等式
- 质量属性计算错误

解决方法：
1. 检查 YAML 中的 assignedInertias 值
2. 在 Creo 中重新计算质量属性
3. 使用简化的惯量估算（如细长杆公式）

---

**问题 3：关节运动范围不正确**

可能原因：
- CSV 中使用了弧度而非度
- 关节类型识别错误

解决方法：
1. 确认 CSV 中位置限制使用**度**
2. 检查 Creo 中的约束类型
3. 验证 joint 元素 type 属性

---

**问题 4：仿真时机器人行为异常**

可能原因：
- 质量属性为零或不合理
- 关节轴线方向错误

解决方法：
1. 检查 URDF 中的 mass 和 inertia 值
2. 在 RViz 中查看关节轴线（RobotModel → Show Axes）
3. 使用 `check_urdf` 工具验证 URDF

---

### 6.2 验证清单

导出前检查：
- [ ] 所有零件使用机制约束
- [ ] 坐标系位于关节轴线上
- [ ] 材料已正确分配
- [ ] CSV 中关节参数单位正确
- [ ] YAML 配置完整

导出后验证：
- [ ] 运行 `check_urdf model.urdf`
- [ ] 在 RViz 中加载 URDF
- [ ] 检查所有链接质量属性
- [ ] 测试关节运动范围

---

## 附录

### A. 惯性张量估算公式

**细长杆绕一端**（长度 L，质量 m）：
```
Ixx = Iyy = (1/3) * m * L²
Izz = (1/12) * m * (3r²) ≈ 0（如果 r 很小）
```

**圆柱体绕中心**（半径 r，长度 L，质量 m）：
```
Ixx = Iyy = (1/12) * m * (3r² + L²)
Izz = (1/2) * m * r²
```

**长方体绕中心**（尺寸 a×b×c，质量 m）：
```
Ixx = (1/12) * m * (b² + c²)
Iyy = (1/12) * m * (a² + c²)
Izz = (1/12) * m * (a² + b²)
```

### B. 参考文献

1. [ROS URDF Tutorial](http://wiki.ros.org/urdf/Tutorials)
2. [Gazebo Inertia Tutorial](http://gazebosim.org/tutorials?tut=inertia)
3. [Creo Toolkit Documentation](https://support.ptc.com/help/creo_toolkit/)
4. [SW2URDF Best Practices](https://github.com/ros/solidworks_urdf_exporter)

---

最后更新：2026-04-04
