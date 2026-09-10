# FullWinRT

一键下载并安装 Windows 全部运行库的工具。支持 .NET Framework、.NET Core/.NET 5+、VC++ Redistributable、DirectX、Windows App Runtime 等全系列运行库，自动检测、并发下载、静默安装。

## ✨ 功能特性

- 📦 **35+ 运行库**：覆盖 .NET Framework 3.5 ~ 4.8.1、.NET Core 3.1、.NET 6/8/9/10、VC++ 2005~2022、DirectX 9.0c、Windows App Runtime、WebView2 等
- ⚡ **并发下载**：多线程并发下载，支持自定义并发数
- 🔧 **静默安装**：下载完成后自动顺序静默安装，无需人工干预
- 📊 **实时进度**：显示每个运行库的下载/安装状态、总进度
- 💾 **开发者模式**：显示下载 URL、文件路径、程序输出等调试信息
- 📝 **日志导出**：支持导出安装日志和安装命令
- 🔄 **断点续传**：临时目录缓存，支持中断后继续
- 🪟 **无控制台窗口**：纯 GUI 应用，无黑框弹窗

## 🖥️ 系统要求

- **操作系统**：Windows 10 / Windows 11（x64）
- **运行环境**：需要 FreePascal 编译环境（Lazarus IDE）
- **磁盘空间**：约 500MB 临时空间（下载RT安装包）

## 🚀 编译方法

### 使用 Lazarus IDE

1. 下载并安装 [Lazarus IDE](https://www.lazarus-ide.org/)（含 FreePascal 编译器）
2. 打开 `FullWinRT.lpi`
3. 菜单 `运行` → `编译`（或按 F9）
4. 编译产物在项目根目录 `FullWinRT.exe`

### 使用命令行

```bash
# 安装 Lazarus 后，使用 lazbuild 编译
lazbuild FullWinRT.lpi

# 或直接使用 fpc
fpc FullWinRT.lpr
```

## 📖 使用方法

1. 运行 `FullWinRT.exe`
2. 在列表中勾选需要安装的运行库（默认全选）
3. 点击「开始下载」按钮
4. 等待下载完成后自动开始安装
5. 全部完成后关闭程序即可

### 菜单功能

- **文件** → 退出 / 导出日志 / 导出安装命令
- **工具** → 选项（开发者模式开关）

## 🛠️ 技术栈

- **语言**：FreePascal (Object Pascal)
- **IDE**：Lazarus
- **GUI 框架**：LCL (Lazarus Component Library)
- **网络**：WinINet API（Windows 原生网络库）
- **多线程**：TThread 自定义下载线程
- **UI 效果**：自绘 Acrylic 毛玻璃、高 DPI 适配

## 📁 项目结构

```
FullWinRT/
├── FullWinRT.lpr        # 项目入口
├── FullWinRT.lpi        # Lazarus 项目配置
├── FullWinRT.manifest   # 应用清单（高 DPI、管理员权限）
├── main.pas              # 主窗体逻辑
├── main.lfm              # 主窗体布局
├── runtimes.pas          # 运行库定义（名称、下载 URL、安装参数）
├── downloadthread.pas    # 下载线程（并发下载、进度回调）
├── utils.pas             # 工具函数（日志、文件操作等）
├── logo.ico              # 应用图标
├── logo.rc               # 图标资源脚本
└── README.md             # 项目说明
```

## 🔧 运行库列表

| 类别 | 包含版本 |
|------|----------|
| .NET Framework | 3.5 SP1, 4.0, 4.5.2, 4.6.2, 4.7.2, 4.8, 4.8.1 |
| .NET Desktop Runtime | Core 3.1, 6.0, 8.0, 9.0, 10.0 (x64/x86) |
| .NET Runtime | 8.0, 9.0, 10.0 (x64) |
| VC++ Redistributable | 2005 SP1, 2008 SP1, 2010 SP1, 2012 Update 4, 2013 Update 5, 2015-2022 (x64/x86) |
| DirectX | 9.0c (June 2010) |
| Windows App Runtime | 1.5 (x64) |
| WebView2 | 最新版 |

## 📄 许可证

[MIT License](LICENSE)

## ⚠️ 免责声明

本工具仅用于方便用户安装官方运行库，所有运行库均从 Microsoft 官方服务器下载，本工具不持有、不修改任何运行库安装包。使用本工具即表示您同意各运行库的官方许可协议。

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 开启 Pull Request
