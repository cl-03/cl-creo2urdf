# cl-creo2urdf 项目文件清单

## 核心源码

### Common Lisp (12 个文件)
- `package.lisp` - 包定义
- `cl-creo2urdf.asd` - ASDF 系统定义
- `src/utils.lisp` - 工具函数、常量、错误处理
- `src/transform.lisp` - 4x4 齐次变换矩阵运算
- `src/creo-ffi.lisp` - CFFI 绑定到 C++ 桥接层
- `src/element-tree.lisp` - ElementTree 解析提取关节信息
- `src/joint.lisp` - URDF 关节结构和验证
- `src/link.lisp` - 连杆和空间惯量计算
- `src/config.lisp` - YAML/CSV 配置文件解析
- `src/urdf-generator.lisp` - URDF XML 生成
- `src/sensors.lisp` - 传感器配置处理
- `src/mesh-export.lisp` - 网格导出 (STL/STEP)
- `src/main.lisp` - 主入口点和导出流程

### C++ 桥接层 (3 个文件)
- `bridge/include/creo_bridge.h` - C API 头文件
- `bridge/src/creo_bridge.cpp` - Creo Toolkit 封装实现
- `bridge/CMakeLists.txt` - CMake 构建配置
- `bridge/bridge.vcxproj` - Visual Studio 项目文件

## Creo 集成配置

### 配置文件 (6 个)
- `config/protk.dat` - Creo 插件注册文件
- `config/protk.dat.in` - protk.dat 模板
- `config/ribbon/cl-creo2urdf.rbn` - Ribbon UI 定义
- `config/text/usascii/creo2urdf.txt` - 消息定义
- `config/text/usascii/ui.txt` - UI 字符串
- `config/text/usascii/ui.dat` - Creo UI 数据格式

### 示例配置 (4 个)
- `config/example-config.yaml` - 完整配置参考
- `config/example-joints.csv` - 关节参数模板
- `config/2bars.yaml` - 双连杆机器人示例
- `config/2bars.csv` - 双连杆关节参数

## Windows 安装程序

### 安装程序文件 (4 个)
- `installer/Creo2UrdfInstaller/Program.cs` - C# GUI 安装程序
- `installer/Creo2UrdfInstaller/Creo2UrdfInstaller.csproj` - .NET 8 项目文件
- `installer/Creo2UrdfInstaller/app.manifest` - 管理员权限清单
- `installer/Creo2UrdfInstaller/urdf_icon.ico` - 图标占位符

### 构建脚本 (2 个)
- `install.bat` - 快速构建和安装脚本
- `cl-creo2urdf.sln` - Visual Studio 解决方案文件

## 示例和脚本

### 示例文件 (2 个)
- `examples/export-script.lisp` - Lisp 导出脚本示例
- `examples/run-export.bat` - 命令行导出脚本

## 测试

### 测试文件 (2 个)
- `tests/package.lisp` - 测试包定义
- `tests/tests.lisp` - 15+ FiveAM 测试用例

## 文档

### 核心文档 (5 个)
- `README.md` - 完整使用文档
- `QUICKSTART.md` - 快速入门指南
- `INSTALL.md` - 详细安装指南
- `DEVELOPERS.md` - 开发者指南
- `RELEASE.md` - 发布检查清单

### 其他文档 (3 个)
- `CHANGELOG.md` - 变更日志
- `PROJECT_SUMMARY.md` - 项目完成总结
- `README_SHORT.md` - 简要说明 (用于 GitHub 首页)
- `LICENSE` - BSD 3-Clause 许可证

## 工具和配置

### 开发工具 (3 个)
- `.gitignore` - Git 忽略规则
- `Doxyfile` - Doxygen 配置文件
- `.git-hooks/pre-commit` - Git 预提交钩子

### 示例/占位符 (2 个)
- `cl-creo2urdf.asd.local.example` - ASDF 本地配置示例
- `output/.gitkeep` - 输出目录占位符

## 统计

| 类别 | 文件数 |
|------|--------|
| Common Lisp 源码 | 12 |
| C++ 源码 | 3 |
| Creo 配置 | 6 |
| 示例配置 | 4 |
| 安装程序 | 4 |
| 构建脚本 | 2 |
| 示例脚本 | 2 |
| 测试文件 | 2 |
| 文档 | 8 |
| 工具/配置 | 5 |
| **总计** | **48** |

---
最后更新：2024-04-04
