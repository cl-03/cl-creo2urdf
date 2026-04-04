# cl-creo2urdf 安装指南

本指南将帮助您完成 cl-creo2urdf 的安装和配置。

## 前置要求

### 必需软件

1. **Creo Parametric 9.0 或更高版本**
   - 必须包含 Toolkit SDK
   - 需要有效的 Toolkit 许可证

2. **Visual Studio 2019/2022**
   - 必须安装 "Desktop development with C++" 工作负载
   - 下载地址：https://visualstudio.microsoft.com/

3. **CMake 3.15 或更高版本**
   - 下载地址：https://cmake.org/download/

### 可选软件

4. **.NET 8 SDK** (用于构建 Windows 安装程序)
   - 下载地址：https://dotnet.microsoft.com/download/dotnet/8.0

5. **Common Lisp** (用于 Lisp 开发/测试)
   - SBCL: http://www.sbcl.org/
   - Clozure CL: https://ccl.clozure.com/

## 安装步骤

### 方法 1: 使用安装脚本 (推荐)

1. **打开命令提示符或 PowerShell**

2. **导航到项目目录**
   ```batch
   cd D:\Claude\cl-creo2urdf
   ```

3. **运行安装脚本**
   ```batch
   install.bat
   ```

4. **等待构建完成**
   - 脚本会自动检测 Creo 安装路径
   - 构建 C++ 桥接库
   - 复制配置文件到正确位置
   - 创建 `protk.dat` 注册文件

5. **验证安装**
   - 启动 Creo Parametric
   - 检查 Ribbon 中是否出现 "cl-creo2urdf" 标签

### 方法 2: 使用 Visual Studio 手动构建

1. **打开解决方案文件**
   - 双击 `cl-creo2urdf.sln` 打开 Visual Studio

2. **配置 Creo 路径**
   - 右键点击项目 → 属性
   - 设置 `CREO_INSTALL_PATH` 环境变量
   - 或手动修改为实际路径，如：`C:\Program Files\PTC\Creo 11.0.3.0\Common Files`

3. **构建项目**
   - 选择 "Release" 配置
   - 按 Ctrl+Shift+B 或选择 Build → Build Solution

4. **复制文件到 Creo**
   
   创建目录结构：
   ```batch
   mkdir "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf"
   mkdir "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\bin"
   mkdir "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\text\usascii"
   mkdir "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\ribbon"
   ```

   复制文件：
   ```batch
   copy bin\Release\creo_bridge.dll "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\bin\"
   copy config\text\usascii\*.txt "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\text\usascii\"
   copy config\ribbon\*.rbn "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\ribbon\"
   ```

5. **创建 protk.dat**
   
   在 Creo 安装目录的父目录下创建 `protk.dat`:
   ```
   name cl-creo2urdf
   Startup DLL
   Allow_stop TRUE
   Delay_start FALSE
   exec_file C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\bin\creo_bridge.dll
   text_dir C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\text
   message_dir C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf\text
   END
   ```

### 方法 3: 使用 CMake 命令行

```batch
# 创建构建目录
mkdir build
cd build

# 配置 (替换为你的 Creo 路径)
cmake ..\bridge -G "Visual Studio 17 2022" -A x64 ^
    -DCREO_TOOLKIT_PATH="C:\Program Files\PTC\Creo 11.0.3.0\Common Files"

# 构建
cmake --build . --config Release

# 安装 (可选)
cmake --install . --prefix "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf"
```

## 配置 Creo

### 方法 A: 使用辅助应用程序注册

1. 启动 Creo Parametric
2. 点击 **工具 (Tools)** → **辅助应用程序 (Auxiliary Applications)** → **连接 (Connect)**
3. 浏览到 `protk.dat` 文件所在位置
4. 选择并打开
5. 插件应该出现在已连接列表中

### 方法 B: 自动加载

将 `protk.dat` 放置在 Creo 启动时自动读取的位置：
- Creo 安装目录的父目录
- 或在 `config.pro` 中添加：`pro_program_dir <path_to_protk.dat>`

## 验证安装

### 步骤 1: 检查 Ribbon UI

启动 Creo 后，应该能在 Ribbon 中看到 **"cl-creo2urdf"** 标签，包含：
- "Export URDF" 按钮
- "Settings" 按钮

### 步骤 2: 检查消息窗口

点击 "Export URDF" 按钮后，消息窗口应显示：
```
[INFO] cl-creo2urdf: Starting export...
```

### 步骤 3: 测试导出

1. 打开一个使用 Pin/Slider 约束的装配体
2. 准备配置文件 (参考 `config/example-config.yaml`)
3. 点击 "Export URDF"
4. 选择配置文件和输出目录
5. 检查输出目录中的 URDF 文件和网格文件

## 常见问题

### 问题 1: 找不到 "cl-creo2urdf" 标签

**解决方案**:
1. 检查 `protk.dat` 是否正确放置
2. 确认 `creo_bridge.dll` 存在于指定路径
3. 重启 Creo
4. 检查 **辅助应用程序** 是否已连接

### 问题 2: 构建失败 "找不到 Creo Toolkit"

**解决方案**:
1. 确认 Creo 安装包含 Toolkit SDK
2. 设置 `CREO_INSTALL_PATH` 环境变量：
   ```batch
   setx CREO_INSTALL_PATH "C:\Program Files\PTC\Creo 11.0.3.0\Common Files"
   ```
3. 重新运行安装脚本

### 问题 3: "Failed to load Creo Bridge"

**解决方案**:
1. 安装 Visual Studio C++ 可再发行组件包
2. 确认 `creo_bridge.dll` 在 PATH 中
3. 检查 Creo 版本兼容性 (需要 9.0+)

### 问题 4: 导出时 "No active Creo model"

**解决方案**:
1. 确保已打开装配体文件
2. 装配体必须使用机构约束 (Pin/Slider 等)，而非普通装配约束

## 卸载

如需卸载插件：

1. **移除插件注册**
   - 删除或重命名 `protk.dat`

2. **删除插件文件**
   ```batch
   rmdir /s "C:\Program Files\PTC\Creo 11.0.3.0\cl-creo2urdf"
   ```

3. **删除构建文件**(可选)
   ```batch
   rmdir /s build
   ```

## 下一步

安装成功后，请参考：
- [QUICKSTART.md](QUICKSTART.md) - 快速开始使用
- [README.md](README.md) - 完整使用文档
- [DEVELOPERS.md](DEVELOPERS.md) - 开发者指南

## 获取帮助

- 查看 [常见问题](README.md#troubleshooting)
- 提交 Issue: https://github.com/cl-creo2urdf/issues
- 参与讨论：https://github.com/cl-creo2urdf/discussions

---
最后更新：2024-04-04
