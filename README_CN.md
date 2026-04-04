# cl-creo2urdf - Creo 到 URDF 导出插件

纯 Common Lisp 实现的 Creo Parametric 到 URDF 格式导出插件，通过 C++ 桥接层集成 Creo Toolkit。

## 文档

- **[QUICKSTART.md](QUICKSTART.md)** - 快速入门指南
- **[INSTALL.md](INSTALL.md)** - 详细安装说明
- **[CONFIG_REFERENCE.md](CONFIG_REFERENCE.md)** - 配置文件参考
- **[API_REFERENCE.md](API_REFERENCE.md)** - Lisp API 文档
- **[DEVELOPERS.md](DEVELOPERS.md)** - 开发者指南
- **[CHANGELOG.md](CHANGELOG.md)** - 更新历史

## 概述

本库用于将 Creo Parametric 装配体导出为 URDF（Unified Robot Description Format）格式。主要由以下部分组成：

1. **C++ 桥接层** - 用 C 接口封装 Creo Toolkit 的 C++ API
2. **Common Lisp 库** - 纯 Lisp 代码，通过 CFFI 调用桥接层
3. **Windows 安装程序** - C# 应用，支持一键安装

## 系统要求

### 开发环境

- **Windows 10/11** (64 位)
- **Creo Parametric 9.0+** (包含 Toolkit SDK)
- **CMake 3.15+**
- **Visual Studio 2019/2022** (包含 C++ 桌面开发工作负载)
- **.NET 8 SDK** (用于安装程序，可选)
- **Common Lisp** (SBCL 2.1+、CCL 1.12+ 或 Allegro CL 10+)

### 运行环境

- **Creo Parametric 9.0+** (包含有效的 Toolkit 许可)
- **cl-creo2urdf.dll** (发布版本中已包含)
- **Quicklisp** (用于 Lisp 依赖管理)

## 快速开始

### 方式一：使用预构建的安装程序（推荐）

1. 从 [Releases](https://github.com/cl-03/cl-creo2urdf/releases) 下载最新版本
2. 以管理员身份运行 `Creo2UrdfInstaller.exe`
3. 安装程序将自动：
   - 检测 Creo 安装路径
   - 复制插件文件
   - 配置 `protk.dat`
   - 创建桌面快捷方式

### 方式二：从源代码构建

```batch
# 克隆仓库
git clone https://github.com/cl-03/cl-creo2urdf.git
cd cl-creo2urdf

# 运行安装脚本（自动检测 Creo）
install.bat
```

### 方式三：手动构建

```batch
# 使用 CMake 配置
mkdir build && cd build
cmake ..\bridge -G "Visual Studio 17 2022" -A x64 ^
    -DCREO_TOOLKIT_PATH="C:\Program Files\PTC\Creo 11.0.3.0\Common Files"

# 构建
cmake --build . --config Release

# 安装（手动复制文件）
copy bin\Release\creo_bridge.dll "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\bin\"
```

## 使用方法

### 从 Creo 界面导出

1. **启动 Creo Parametric**
2. **打开装配体** (必须使用 Pin/Slider/Ball/Fixed 约束)
3. **点击ribbon 中的 "cl-creo2urdf" 标签页**
4. **点击 "Export URDF" 按钮**
5. **选择配置文件**：
   - `config.yaml` - 导出参数
   - `joints.csv` - 关节限制和动力学参数
6. **选择输出目录**

### 从 Common Lisp 调用

```lisp
;; 加载系统
(asdf:load-system :cl-creo2urdf)

;; 导出 URDF
(cl-creo2urdf:run-creo2urdf
  :yaml-file "path/to/config.yaml"
  :csv-file "path/to/joints.csv"
  :output-path "path/to/output/")
```

### 命令行批处理模式

```batch
REM 设置环境变量
set CREO_INSTALL_PATH=C:\Program Files\PTC\Creo 11.0.3.0\Common Files

REM 使用 SBCL 运行 Lisp 脚本
sbcl --load "export-script.lisp" ^
     --eval "(cl-creo2urdf:run-creo2urdf :yaml-file \"config.yaml\" :csv-file \"joints.csv\" :output-path \"output/\")" ^
     --quit
```

## 配置文件

`config/` 目录中提供了示例配置文件：

- `example-config.yaml` - 包含所有选项的完整示例
- `example-joints.csv` - CSV 关节参数模板
- `2bars.yaml` 和 `2bars.csv` - 简单的双连杆机器人示例
- `example-output.urdf` - 导出的 URDF 文件示例

### YAML 配置文件示例

```yaml
# URDF 中的机器人名称
robotName: "my_robot"

# 重命名映射（Creo 名称 → URDF 名称）
rename:
  BAR--BAR_LONGER: joint1
  BASE_LINK: base_link

# 根链接和原点
root: "base_link"
originXYZ: [0.0, 0.0, 0.0]
originRPY: [0.0, 0.0, 0.0]

# 网格导出设置
exportMeshes: true
meshFormat: "stl_binary"
meshQuality: 5
scale: [0.001, 0.001, 0.001]  # 毫米转米

# 分配的质量（千克）
assignedMasses:
  link1: 1.5
  link2: 2.0

# 分配的惯量（kg*m^2）
assignedInertias:
  - linkName: link1
    xx: 0.001
    yy: 0.002
    zz: 0.001

# 导出的额外坐标系
exportedFrames:
  - frameName: SCSYS_TOOL
    frameReferenceLink: tool_link
    exportedFrameName: tool_frame

# 传感器配置
sensors:
  - linkName: base_link
    frameName: SCSYS_IMU
    sensorType: imu
    updateRate: 100.0
```

### CSV 关节配置文件示例

```csv
joint_name,lower_limit,upper_limit,velocity_limit,effort_limit,damping,friction
joint1,-180,180,10.0,100.0,0.1,0.05
joint2,-90,90,5.0,50.0,0.05,0.02
```

**注意：** 位置限制对于旋转关节使用**度（degrees）**，对于移动关节使用**米（meters）**。

## 装配体要求

为了成功导出 URDF，Creo 装配体必须满足以下要求：

1. **使用机制约束**（而非装配约束）：
   - **Pin（销钉）** → 旋转关节（Revolute）
   - **Slider（滑块）** → 移动关节（Prismatic）
   - **Ball（球）** → 球关节（Spherical，导出为 3 个旋转关节）
   - **Fixed/Weld（固定/焊接）** → 固定关节（Fixed）

2. **在每个零件上定义坐标系**：
   - 默认：使用找到的第一个坐标系
   - 自定义：在 YAML 的 `linkFrames` 部分指定

3. **具有有效的质量属性**：
   - 在 YAML 中手动分配，或
   - 从 Creo 模型自动计算

## 项目结构

```
cl-creo2urdf/
├── bridge/                 # C++ 桥接层
│   ├── include/creo_bridge.h   # C API 头文件
│   ├── src/creo_bridge.cpp     # C API 实现
│   └── CMakeLists.txt          # CMake 构建配置
├── src/                    # Common Lisp 源代码
│   ├── utils.lisp          # 工具函数、常量、错误处理
│   ├── transform.lisp      # 4x4 变换矩阵操作
│   ├── creo-ffi.lisp       # CFFI 绑定
│   ├── element-tree.lisp   # 从 Creo 提取关节信息
│   ├── joint.lisp          # URDF 关节生成
│   ├── link.lisp           # 链接和惯量处理
│   ├── config.lisp         # YAML/CSV 解析
│   ├── urdf-generator.lisp # URDF XML 生成
│   ├── sensors.lisp        # 传感器配置
│   ├── mesh-export.lisp    # 网格导出（STL/STEP）
│   └── main.lisp           # 入口函数
├── installer/              # Windows 安装程序（C#/.NET 8）
│   └── Creo2UrdfInstaller/
│       ├── Program.cs
│       ├── Creo2UrdfInstaller.csproj
│       └── app.manifest
├── config/                 # Creo 插件配置
│   ├── protk.dat           # 插件注册
│   ├── protk.dat.in        # 模板
│   ├── ribbon/cl-creo2urdf.rbn  # Ribbon UI
│   ├── text/usascii/       # 消息文件
│   ├── example-config.yaml # YAML 配置示例
│   ├── example-joints.csv  # 关节参数示例
│   ├── 2bars.yaml          # 简单机器人示例
│   └── 2bars.csv
├── examples/               # 示例脚本
│   ├── export-script.lisp
│   └── run-export.bat
├── tests/                  # FiveAM 测试套件
│   ├── package.lisp
│   └── tests.lisp
├── install.bat             # 快速安装脚本
├── cl-creo2urdf.asd        # ASDF 系统定义
├── package.lisp            # 包定义
└── README.md               # 本文件
```

## 构建 Lisp 库

```lisp
;; 使用 Quicklisp
(pushnew #P"/path/to/cl-creo2urdf/" asdf:*central-registry*)
(ql:quickload :cl-creo2urdf)

;; 或手动加载
(asdf:load-system :cl-creo2urdf)
```

## 测试

```lisp
;; 运行测试套件
(asdf:test-system :cl-creo2urdf)

;; 或直接运行
(cl-creo2urdf/tests:run-all-tests)
```

## 故障排除

### "Failed to load Creo Bridge"

1. 确保 `creo_bridge.dll` 在 PATH 中或与 Lisp 同一目录
2. 检查 Creo 是否正确安装，`CREO_INSTALL_PATH` 是否已设置
3. 验证 Visual Studio C++ 运行库是否已安装

### "No active Creo model"

1. 插件需要 Creo 处于运行状态
2. 在点击 Export 前先加载装配体
3. 批处理模式下，使用命令行接口

### "Joint type not supported"

仅支持以下约束类型：
- Pin（销钉）→ 旋转关节
- Slider（滑块）→ 移动关节
- Ball（球）→ 球关节（导出为 3 个旋转关节）
- Fixed/Weld（固定/焊接）→ 固定关节

### 网格导出失败

1. 检查零件是否有有效的坐标系
2. 验证输出目录的写入权限
3. 尝试使用 ASCII 格式代替二进制格式

## 许可证

BSD-3-Clause 许可证 - 详见 [LICENSE](LICENSE) 文件。

## 参考资料

- [Creo Toolkit 文档](https://support.ptc.com/help/creo_toolkit/)
- [URDF 规范](http://wiki.ros.org/urdf/XML)
- [iDynTree](https://github.com/robotology/idyntree)
- 原始 C++ 项目：[mesh-iit/creo2urdf](https://github.com/mesh-iit/creo2urdf)

## 相关项目

- [cl-creo2urdf](https://github.com/cl-creo2urdf/cl-creo2urdf) - 本项目
- [URDF.jl](https://github.com/JuliaRobotics/URDF.jl) - Julia URDF 解析器
- [robotics-toolbox-python](https://github.com/petercorke/robotics-toolbox-python) - Python 机器人工具箱

## 获取帮助

- **文档**：参见本目录中的文档文件
- **问题报告**：https://github.com/cl-creo2urdf/issues
- **讨论**：https://github.com/cl-creo2urdf/discussions
