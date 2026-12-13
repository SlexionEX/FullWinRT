# FullWinRT

**Windows 运行库一键下载安装器** —— Lazarus / FreePascal 编写的 Win64 GUI 工具。

勾选需要的运行库 → 并发下载 → 静默安装，全流程在图形界面里完成，不用碰命令行。

![界面](docs/screenshot_main.png)

---

## 特性

| | |
|---|---|
| **47 个运行库条目** | .NET Framework / .NET 现代版 / VC++ 运行库 / Windows App Runtime / DirectX / WebView2 |
| **架构自动过滤** | ARM64 专属项在 x64 机器上自动隐藏（x64 机器显示 41 项） |
| **并发下载** | 可调并发数（默认 3），每个运行库独立进度 |
| **断点续传** | 临时目录缓存，中断后继续，不重复下载 |
| **静默安装** | 下载完成后按顺序自动静默安装，无需人工干预 |
| **离线载荷** | exe 同级放 `payload\` 目录，命中则完全不联网 |
| **日志 / 命令导出** | 可导出安装日志与可复现的安装批处理 |
| **无黑框** | `{$apptype gui}`，纯 GUI 程序，不弹控制台 |

## 运行库分类

| 类别 | 条目数 | 内容 |
|---|---|---|
| `.NET Framework` | 7 | 3.5 SP1 / 4.0 / 4.5.2 / 4.6.2 / 4.7.2 / 4.8 / 4.8.1 |
| `.NET Modern` | 21 | Core 3.1、.NET 5 / 6 / 7 / 8 / 9 / 10（x64 / x86 / ARM64） |
| `VC++ Redist` | 13 | 2005 SP1 / 2008 SP1 / 2010 SP1 / 2012 U4 / 2013 U5 / 2015-2022（x64 / x86 / ARM64） |
| `Windows App Runtime` | 3 | 1.5 (x64) / 1.7 (x64) / 1.7 (ARM64) |
| `DirectX` | 1 | 9.0c (June 2010) |
| `WebView2` | 1 | 自动检测 x64 / x86 |
| `Other` | 1 | XNA Framework 4.0（老游戏用） |

## 系统要求

| | |
|---|---|
| **系统** | Windows 10 / 11（x64 / ARM64，按架构自动过滤） |
| **权限** | 安装运行库需要管理员权限（程序会主动提示并请求提权重启） |
| **临时空间** | 按勾选项，最大约 1.7 GB（默认勾选约 41 项） |
| **网络** | 默认从 Microsoft 官方地址下载；也可使用离线 `payload\` 目录 |

## 构建

要求 **Lazarus IDE**（含 FreePascal 编译器），目标 **Win64**。

```powershell
.\build.ps1
```

`build.ps1` **不含任何机器专用路径**：

1. 扫描常见位置找 `lazbuild.exe`（`C:\lazarus`、`%ProgramFiles%\Lazarus`、
   `%LOCALAPPDATA%\Programs\Lazarus`、`D:\Programs\lazarus` …）
2. 在 `<lazarus>\fpc\<版本>\bin\x86_64-win64\` 下找 `fpc.exe` 并加入 `PATH`
   （lazbuild 在 PATH 里找不到 fpc 会直接报
   `InitializeFppkg failed: Could not find a fpc executable in the PATH`）
3. 以 `--ws=win32` 调用 lazbuild

> ⚠️ **部件是 `win32` 而不是 `win64`** —— Lazarus 3.x 没有独立的 win64 部件，
> 64 位目标由 `.lpi` 里的 `TargetOS=win64` / `TargetCPU=x86_64` 决定。
> 传 `--ws=win64` 会报 `Can't find unit AllLCLIntfUnits`。

手工等价命令：

```powershell
lazbuild --ws=win32 FullWinRT.lpi
```

用 Lazarus IDE 打开 `FullWinRT.lpi` 直接编译也可以。

## 使用

1. 运行 `FullWinRT.exe`
2. 列表里勾选需要的运行库（默认全选；「全选/反选」按钮可一键切换）
3. 需要的话在「下载设置」里调整并发下载数
4. 点「开始下载并安装」
5. 下载完自动进入静默安装；全部完成后按提示重启

### 菜单

- **文件** → 退出 / 导出日志 / 导出安装命令
- **工具** → 选项（开发者模式：显示下载 URL、文件路径、程序输出）

### 离线载荷

把离线安装包放到 exe 同级的 `payload\` 目录（**目录名必须是 `payload`**，且与 exe 同级）：

```
<FullWinRT.exe 所在目录>\
    FullWinRT.exe
    payload\
        dotnet8-desktop-x64.exe
        vc_redist.x64.exe
        ...
```

日志区出现「离线载荷: <路径>（命中则不再联网下载）」即表示识别成功，
命中的项直接复制安装，缺的才联网下载。

详见 [docs/payload-README.md](docs/payload-README.md)。

## 目录结构

```
FullWinRT/
├── FullWinRT.lpr          程序入口（GUI 子系统、Per-Monitor V2 DPI）
├── FullWinRT.lpi          Lazarus 项目配置
├── FullWinRT.manifest     应用清单（Win10/11 兼容性声明）
├── main.pas / main.lfm    主窗体逻辑与布局
├── runtimes.pas           运行库定义（名称 / URL / 大小 / 安装参数 / 架构）
├── downloadthread.pas     下载线程（并发、进度回调）
├── utils.pas              工具函数（日志、文件、提权重启）
├── logo.ico / logo.rc     图标
├── build.ps1              构建脚本（自动定位 Lazarus + FPC）
├── tools/
│   ├── payload_urls.tsv   离线载荷清单（文件名 / URL / 精确字节数）
│   ├── gen_payload_list.py 生成上面那份清单
│   └── fetch_payload.sh   服务器端批量抓取（断点续传 + 重试）
└── docs/
    ├── screenshot_main.png
    └── payload-README.md
```

## 离线载荷工具

`tools/` 下三个脚本用于在服务器上准备离线安装包：

```bash
# 1) 重新生成清单（抓取 Microsoft 官方 release-metadata）
python3 tools/gen_payload_list.py > tools/payload_urls.tsv

# 2) 按清单批量下载（断点续传，失败自动重试）
bash tools/fetch_payload.sh tools/payload_urls.tsv ./payload 6
```

`gen_payload_list.py` 里记录了为什么不能直接用 `runtimes.pas` 的 URL：
`aka.ms/dotnet-core/3.1/...` 现在指向 `cn.bing.com`（3.1 已 EOL），
`dotnetfx35.exe` / `xnafx40.msi` 已下架（400），
`fwlink/?linkid=780597` 只给 1.4 MB 的联网安装器而非离线包。

## 许可

MIT License —— 见 [LICENSE](LICENSE)。

Copyright (c) 2026 Slexion

> 所有运行库均从 Microsoft 官方渠道下载，本工具不持有、不修改任何安装包。
> 使用本工具即表示你同意各运行库的官方许可协议。
