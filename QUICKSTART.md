# Quick Start Guide
# 快速入门指南

This guide helps you get started with cl-creo2urdf in minutes.

本指南帮助您在几分钟内开始使用 cl-creo2urdf。

## Prerequisites
## 前提条件

Before you begin, ensure you have:

开始之前，请确保您已安装：

1. **Creo Parametric 9.0 or later** with Toolkit SDK installed
   Creo Parametric 9.0 或更高版本，已安装 Toolkit SDK
   
2. **Visual Studio 2019/2022** with "Desktop development with C++" workload
   Visual Studio 2019/2022，已安装"C++ 桌面开发"工作负载
   
3. **CMake 3.15 or later**
   CMake 3.15 或更高版本
   
4. **Common Lisp** (SBCL recommended)
   Common Lisp（推荐 SBCL）

## Installation
## 安装

### Option 1: Run the Install Script (Recommended)
### 方式一：运行安装脚本（推荐）

1. Open a Command Prompt or PowerShell
   打开命令提示符或 PowerShell
   
2. Navigate to the cl-creo2urdf directory
   导航到 cl-creo2urdf 目录
   
3. Run:
   运行：
   ```batch
   install.bat
   ```

The script will:

脚本将自动：

- Detect your Creo installation / 检测 Creo 安装路径
- Build the C++ bridge library / 构建 C++ 桥接库
- Copy plugin files to the correct locations / 复制插件文件到正确位置
- Create the `protk.dat` configuration / 创建 `protk.dat` 配置文件

### Option 2: Build Manually
### 方式二：手动构建

```batch
# Create build directory / 创建构建目录
mkdir build
cd build

# Configure with CMake / 使用 CMake 配置
cmake ..\bridge -G "Visual Studio 17 2022" -A x64 ^
    -DCREO_TOOLKIT_PATH="C:\Program Files\PTC\Creo 11.0.3.0\Common Files"

# Build / 构建
cmake --build . --config Release

# Copy files manually / 手动复制文件
copy bin\Release\creo_bridge.dll "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\bin\"
```

## Usage
## 使用方法

### From Creo UI
### 从 Creo 界面导出

1. **Start Creo Parametric** / 启动 Creo Parametric
2. **Open your assembly** (ensure it uses Pin/Slider/Ball constraints)
   打开装配体（确保使用 Pin/Slider/Ball 约束）
3. **Click the "cl-creo2urdf" tab** in the ribbon
   点击 ribbon 中的"cl-creo2urdf"标签页
4. **Click "Export URDF"**
   点击"Export URDF"按钮
5. **Select your configuration files**:
   选择配置文件：
   - `config.yaml` - Export parameters / 导出参数
   - `joints.csv` - Joint limits and dynamics / 关节限制和动力学参数
6. **Choose output directory** / 选择输出目录

### From Lisp REPL
### 从 Lisp REPL 调用

```lisp
;; Load Quicklisp (if not already loaded) / 加载 Quicklisp
(load "quicklisp/setup.lisp")
(ql:quickload :cffi)
(ql:quickload :trivial-features)

;; Load cl-creo2urdf / 加载 cl-creo2urdf
(asdf:load-system :cl-creo2urdf)

;; Run export / 运行导出
(cl-creo2urdf:run-creo2urdf
  :yaml-file "path/to/config.yaml"
  :csv-file "path/to/joints.csv"
  :output-path "output/")
```

## Configuration Files
## 配置文件

### YAML Configuration (config.yaml)
### YAML 配置文件

```yaml
robotName: "my_robot"
root: "base_link"
scale: [0.001, 0.001, 0.001]  # mm to meters / 毫米转米
exportMeshes: true
meshFormat: "stl_binary"
assignedMasses:
  base_link: 5.0
  arm_link: 2.5
```

### CSV Joint Parameters (joints.csv)
### CSV 关节参数

```csv
joint_name,lower_limit,upper_limit,velocity_limit,effort_limit,damping,friction
joint1,-180,180,10.0,100.0,0.1,0.05
joint2,-90,90,5.0,50.0,0.05,0.02
```

## Verifying Installation
## 验证安装

1. Start Creo Parametric / 启动 Creo Parametric
2. Look for the **"cl-creo2urdf" tab** in the ribbon
   查找 ribbon 中的 **"cl-creo2urdf"** 标签页
3. If not visible, check `Tools > Auxiliary Applications > Connect`
   如果不可见，请检查 `Tools > Auxiliary Applications > Connect`

## Troubleshooting
## 故障排除

### "cl-creo2urdf tab not visible"
### "cl-creo2urdf 标签页不可见"

- Ensure `protk.dat` is in your Creo installation directory
  确保 `protk.dat` 在 Creo 安装目录中
- Check that `creo_bridge.dll` is in the plugin bin folder
  检查 `creo_bridge.dll` 在插件 bin 文件夹中
- Restart Creo after installation
  安装后重启 Creo

### "Failed to load Creo Bridge"
### "加载 Creo Bridge 失败"

- Verify Visual Studio C++ redistributables are installed
  验证 Visual Studio C++ 运行库已安装
- Check that `creo_bridge.dll` is in the PATH
  检查 `creo_bridge.dll` 在 PATH 中
- Ensure Creo is properly installed
  确保 Creo 正确安装

### "No active Creo model"
### "没有活动的 Creo 模型"

- Open an assembly before clicking Export
  在点击 Export 前打开装配体
- Ensure the assembly uses mechanism constraints (Pin, Slider, etc.)
  确保装配体使用机制约束（Pin、Slider 等）

## Next Steps
## 下一步

- See `config/example-config.yaml` for all configuration options
  查看 `config/example-config.yaml` 了解所有配置选项
- Review `README.md` for detailed documentation
  查看 `README.md` 了解详细文档
- Run tests: `(asdf:test-system :cl-creo2urdf)`
  运行测试：`(asdf:test-system :cl-creo2urdf)`

## Getting Help
## 获取帮助

- Check the [README.md](README.md) for full documentation
  查看 [README.md](README.md) 了解完整文档
- Report issues at: https://github.com/cl-creo2urdf/issues
  报告问题：https://github.com/cl-creo2urdf/issues
