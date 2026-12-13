#Requires -Version 5.1
<#
.SYNOPSIS
    构建 FullWinRT（Lazarus / FreePascal，Win64 GUI）。

.DESCRIPTION
    自动定位 Lazarus 与 FreePascal 编译器，全程不含任何机器专用路径：

      * lazbuild.exe : 扫描常见安装位置（C:\lazarus、%ProgramFiles%、%LOCALAPPDATA%\Programs\ 等）
      * fpc.exe      : 在 <lazarus>\fpc\<版本>\bin\<目标>\ 下查找，并加入 PATH
                        （lazbuild 找不到 PATH 里的 fpc 会直接报
                         "InitializeFppkg failed: Could not find a fpc executable in the PATH"）

    目标部件是 win32 —— Lazarus 3.x 没有独立的 win64 部件，
    win64 由 .lpi 里的 TargetOS/TargetCPU 组合决定。

.EXAMPLE
    .\build.ps1
.EXAMPLE
    .\build.ps1 -Lazarus 'D:\Programs\lazarus'
#>
[CmdletBinding()]
param(
    [string]$Lazarus = "",
    [string]$Fpc = "",
    [string]$Output = "FullWinRT.exe"
)

$ErrorActionPreference = "Stop"
Set-Location -Path $PSScriptRoot

function Write-Step($msg) { Write-Host "==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "    [OK] $msg" -ForegroundColor Green }

# --- 1. 定位 lazbuild ------------------------------------------------------
Write-Step "定位 lazbuild"
$lazRoots = @()
if ($Lazarus) { $lazRoots += $Lazarus }
$lazRoots += @(
    "C:\lazarus",
    "${env:ProgramFiles}\Lazarus",
    "${env:ProgramFiles(x86)}\Lazarus",
    "${env:LOCALAPPDATA}\Programs\Lazarus",
    "D:\Programs\lazarus",
    "D:\lazarus"
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique

$lazbuild = $null
foreach ($r in $lazRoots) {
    $c = Join-Path $r "lazbuild.exe"
    if (Test-Path $c) { $lazbuild = (Resolve-Path $c).Path; break }
}
if (-not $lazbuild) {
    Write-Host "[FAIL] 找不到 lazbuild.exe。" -ForegroundColor Red
    Write-Host "       请安装 Lazarus：https://www.lazarus-ide.org/" -ForegroundColor Red
    Write-Host "       或用 -Lazarus <安装目录> 指定路径。" -ForegroundColor Red
    exit 1
}
$lazDir = Split-Path -Parent $lazbuild
Write-Ok "$lazbuild"

# --- 2. 定位 fpc -----------------------------------------------------------
Write-Step "定位 FreePascal 编译器"
if (-not $Fpc) {
    $fpcCands = @()
    foreach ($r in $lazRoots) {
        $fpcBase = Join-Path $r "fpc"
        if (Test-Path $fpcBase) {
            $fpcCands += Get-ChildItem -Path $fpcBase -Directory -ErrorAction SilentlyContinue |
                         ForEach-Object { Join-Path $_.FullName "bin\x86_64-win64\fpc.exe" }
        }
    }
    # 主配置里的 Lazarus 目录优先（lazbuild 实际用的是它）
    $primary = Join-Path $env:LOCALAPPDATA "lazarus"
    if (Test-Path $primary) {
        $fpcCands = @(Get-ChildItem -Path (Join-Path $primary "fpc") -Directory -ErrorAction SilentlyContinue |
                      ForEach-Object { Join-Path $_.FullName "bin\x86_64-win64\fpc.exe" }) + $fpcCands
    }
    $Fpc = $fpcCands | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $Fpc) {
    Write-Host "[FAIL] 找不到 fpc.exe。lazbuild 需要 PATH 中存在 FreePascal 编译器。" -ForegroundColor Red
    Write-Host "       可用 -Fpc <fpc.exe 路径> 指定。" -ForegroundColor Red
    exit 1
}
$env:PATH = (Split-Path -Parent $Fpc) + ";" + $env:PATH
Write-Ok $Fpc

# --- 3. 构建 ---------------------------------------------------------------
Write-Step "编译 FullWinRT.lpi（部件 win32 / 目标 win64）"
& $lazbuild --ws=win32 "FullWinRT.lpi"
if ($LASTEXITCODE -ne 0) { Write-Host "[FAIL] 编译失败（exit $LASTEXITCODE）" -ForegroundColor Red; exit 1 }

if (-not (Test-Path $Output)) { Write-Host "[FAIL] 未生成 $Output" -ForegroundColor Red; exit 1 }
$len = (Get-Item $Output).Length
Write-Host ""
Write-Host "[DONE] $Output  ($([math]::Round($len / 1MB, 1)) MB)" -ForegroundColor Green
