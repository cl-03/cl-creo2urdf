# cl-creo2urdf 开发者指南

本指南为 cl-creo2urdf 的开发者提供详细的架构说明、代码规范和扩展指南。

## 目录

1. [项目架构](#1-项目架构)
2. [核心模块](#2-核心模块)
3. [数据流](#3-数据流)
4. [开发环境设置](#4-开发环境设置)
5. [代码规范](#5-代码规范)
6. [测试指南](#6-测试指南)
7. [调试技巧](#7-调试技巧)
8. [扩展开发](#8-扩展开发)

---

## 1. 项目架构

### 1.1 整体架构

```
┌─────────────────────────────────────────────────────────────┐
│                      Creo Parametric                        │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              C++ Bridge Layer                       │    │
│  │  (creo_bridge.cpp - 封装 Creo Toolkit C++ API)     │    │
│  └─────────────────────────────────────────────────────┘    │
│                              │                                │
│                              │ C Interface                    │
└──────────────────────────────│────────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│                    Common Lisp (CFFI)                       │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              creo-ffi.lisp                          │    │
│  │              (CFFI 绑定到 C Bridge)                 │    │
│  └─────────────────────────────────────────────────────┘    │
│                              │                                │
│         ┌────────────────────┼────────────────────┐          │
│         │                    │                    │          │
│         ▼                    ▼                    ▼          │
│  ┌─────────────┐    ┌─────────────┐    ┌─────────────┐      │
│  │ element-    │    │   joint.    │    │   link.     │      │
│  │ tree.lisp   │    │   lsp       │    │   lsp       │      │
│  └─────────────┘    └─────────────┘    └─────────────┘      │
│         │                    │                    │          │
│         └────────────────────┼────────────────────┘          │
│                              │                                │
│                              ▼                                │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              urdf-generator.lisp                    │    │
│  │              (URDF XML 生成)                        │    │
│  └─────────────────────────────────────────────────────┘    │
│                              │                                │
│                              ▼                                │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              mesh-export.lisp                       │    │
│  │              (STL/STEP 网格导出)                    │    │
│  └─────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────┘
```

### 1.2 目录结构

```
cl-creo2urdf/
├── src/                      # Common Lisp 源代码
│   ├── package.lisp          # 包定义
│   ├── utils.lisp            # 工具函数、常量
│   ├── transform.lisp        # 4x4 变换矩阵
│   ├── creo-ffi.lisp         # CFFI 绑定
│   ├── element-tree.lisp     # 关节树构建
│   ├── joint.lisp            # URDF 关节
│   ├── link.lisp             # URDF 链接
│   ├── config.lisp           # YAML/CSV 解析
│   ├── urdf-generator.lisp   # URDF 生成
│   ├── sensors.lisp          # 传感器支持
│   ├── mesh-export.lisp      # 网格导出
│   └── main.lisp             # 入口函数
├── bridge/                   # C++ 桥接层
│   ├── include/creo_bridge.h
│   └── src/creo_bridge.cpp
├── config/                   # Creo 插件配置
├── installer/                # Windows 安装程序
├── tests/                    # 测试套件
└── docs/                     # 文档
```

---

## 2. 核心模块说明

### 2.1 utils.lisp

提供基础工具函数和常量定义：

- 日志级别管理
- 数学常量（pi, deg-to-rad）
- 字符串工具函数
- 错误条件定义

### 2.2 transform.lisp

4x4 齐次变换矩阵操作：

- 变换矩阵创建和复制
- 矩阵乘法
- 矩阵求逆
- 转换为 URDF XYZ 和 RPY 格式

### 2.3 creo-ffi.lisp

CFFI 绑定到 C++ Bridge，包含：

- Creo Toolkit 初始化/关闭
- 装配体遍历
- 约束信息提取
- 质量属性获取
- 网格导出

### 2.4 element-tree.lisp

从 Creo 提取的约束信息构建关节树：

- Constraint 特征识别
- 关节类型映射
- 父子关系构建
- 变换矩阵计算

### 2.5 joint.lisp

URDF 关节生成：

- 关节结构定义
- 关节限制验证
- CSV 参数合并
- XML 生成

### 2.6 link.lisp

URDF 链接和惯量计算：

- 质量属性提取
- 空间惯量计算
- 碰撞几何体简化
- XML 生成

### 2.7 urdf-generator.lisp

URDF XML 生成：

- 文档结构构建
- XML 转义
- 材料和颜色
- 传感器和插件

### 2.8 mesh-export.lisp

STL/STEP 网格导出：

- Creo 网格导出 API
- 二进制 STL 格式化
- Unicode 名称处理
- 文件 sanitization

---

## 3. 数据流

### 3.1 导出流程

```
1. 读取配置文件 (YAML/CSV)
      ↓
2. 初始化 Creo Bridge (CFFI)
      ↓
3. 获取当前装配体句柄
      ↓
4. 提取约束信息 (Feature 遍历)
      ↓
5. 构建关节树 (ElementTree)
      ↓
6. 为每个零件:
   - 提取质量属性
   - 导出网格文件
      ↓
7. 读取 CSV 关节参数
      ↓
8. 生成 URDF XML
      ↓
9. 写入输出文件
```

### 3.2 关键数据结构

- `creo2urdf-config` - 配置结构
- `tree-node` - 关节树节点
- `urdf-context` - URDF 输出上下文
- `urdf-joint` - URDF 关节
- `urdf-link` - URDF 链接

---

## 4. 开发环境设置

### 4.1 安装依赖

```lisp
;; 使用 Quicklisp
(ql:quickload :cffi)
(ql:quickload :trivial-features)
(ql:quickload :fiveam)  ; 测试
```

### 4.2 构建 C++ Bridge

```batch
cd bridge
mkdir build && cd build
cmake .. -G "Visual Studio 17 2022" -A x64
cmake --build . --config Debug
```

### 4.3 加载开发环境

```lisp
;; 添加项目到 ASDF 源
(pushnew #P"/path/to/cl-creo2urdf/" asdf:*central-registry*)

;; 加载系统
(asdf:load-system :cl-creo2urdf)

;; 运行测试
(asdf:test-system :cl-creo2urdf)
```

---

## 5. 代码规范

### 5.1 命名约定

- 函数和变量：小写，连字符分隔
- 常量：大写，加号包围
- 结构体：小写，带描述性前缀
- 导出符号：使用文档字符串

### 5.2 错误处理

- 定义条件类型
- 信号条件
- 处理条件

### 5.3 文档字符串

所有导出的函数应包含完整的文档字符串。

---

## 6. 测试指南

### 6.1 运行测试

```lisp
(asdf:test-system :cl-creo2urdf)
```

### 6.2 测试覆盖

关键测试领域：
- 变换矩阵运算
- URDF XML 生成
- YAML/CSV 解析
- 关节类型验证
- 惯量计算

---

## 7. 调试技巧

### 7.1 日志记录

```lisp
(setf *log-level* :debug)
(log-message :info "Message: ~A" data)
```

### 7.2 Creo Toolkit 调试

```lisp
(defun check-creo-status ()
  (let ((status (creo-get-status)))
    (format t "Creo status: ~A~%" status)))
```

### 7.3 中间输出

保存中间结果用于调试。

---

## 8. 扩展开发

### 8.1 添加新的关节类型

1. 在 `creo-ffi.lisp` 中添加 CFFI 绑定
2. 在 `joint.lisp` 中添加类型处理
3. 在 `element-tree.lisp` 中添加约束识别

### 8.2 添加新的传感器类型

1. 在 `sensors.lisp` 中添加传感器类型
2. 添加传感器 XML 生成函数

### 8.3 添加新的网格格式

1. 在 `mesh-export.lisp` 中添加格式支持
2. 实现导出函数

### 8.4 自定义 URDF 扩展

使用 `xmlBlobs` 配置添加自定义 XML 元素。

---

## 附录

### A. CFFI 绑定示例

```lisp
(cffi:defcfun ("creo_init" %creo-init) :int)

(defun creo-init ()
  (let ((result (%creo-init)))
    (unless (zerop result)
      (error "Creo initialization failed"))))
```

### B. 结构体定义示例

```lisp
(defstruct (urdf-joint (:constructor make-urdf-joint))
  name
  type
  parent
  child
  origin
  axis
  limit
  dynamics)
```

### C. 错误处理示例

```lisp
(define-condition creo-export-error (error)
  ((message :initarg :message :reader message)))

(handler-case
    (export-operation)
  (creo-export-error (e)
    (log-error (message e))))
```

---

最后更新：2026-04-04
