unit runtimes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Windows;

type
  TRuntimeItem = record
    Name: string;
    URL: string;
    FileName: string;
    SilentArgs: string;
    Category: string;
    Is64BitOnly: Boolean;
    SizeMB: Integer;
    DefaultSelected: Boolean;
    { 目标架构：'' / 'any' = 通用；'arm64' = 只在 ARM64 系统上可见。
      x64/x86 包在 ARM64 上走仿真仍可安装，所以通用项不做限制。 }
    Arch: string;
  end;

  TRuntimeArray = array of TRuntimeItem;

function GetAllRuntimes: TRuntimeArray;
{ 本机原生架构：'x64' / 'x86' / 'arm64' / 'unknown' }
function HostArchName: string;
{ 该条目是否应在当前系统上显示（架构 + 64 位两项检查） }
function VisibleOnHost(const AItem: TRuntimeItem; AIs64: Boolean): Boolean;

implementation

function GetAllRuntimes: TRuntimeArray;
var
  i: Integer;
begin
  SetLength(Result, 47);

  // ========== .NET Framework（传统桌面）==========
  Result[0].Name := '.NET Framework 3.5 SP1 [Win10/11系统内置，建议从Windows功能启用]';
  Result[0].URL := 'https://download.microsoft.com/download/2/0/E/20E90413-7135-436B-AA93-08E8846F759D/dotnetfx35.exe';
  Result[0].FileName := 'dotnetfx35.exe';
  Result[0].SilentArgs := '/quiet /norestart /ceipconsent';
  Result[0].Category := '.NET Framework';
  Result[0].Is64BitOnly := False;
  Result[0].SizeMB := 231;
  Result[0].DefaultSelected := False;

  Result[1].Name := '.NET Framework 4.0';
  Result[1].URL := 'https://download.microsoft.com/download/9/5/A/95A9616B-7A37-4AF6-BC36-D6EA96C8DAAE/dotNetFx40_Full_x86_x64.exe';
  Result[1].FileName := 'dotnetfx40.exe';
  Result[1].SilentArgs := '/quiet /norestart';
  Result[1].Category := '.NET Framework';
  Result[1].Is64BitOnly := False;
  Result[1].SizeMB := 48;

  Result[2].Name := '.NET Framework 4.5.2';
  Result[2].URL := 'https://download.microsoft.com/download/E/2/1/E21644B5-2DF2-47C2-91BD-63C560427900/NDP452-KB2901907-x86-x64-AllOS-ENU.exe';
  Result[2].FileName := 'ndp452.exe';
  Result[2].SilentArgs := '/quiet /norestart';
  Result[2].Category := '.NET Framework';
  Result[2].Is64BitOnly := False;
  Result[2].SizeMB := 66;

  Result[3].Name := '.NET Framework 4.6.2';
  { linkid=780597 是联网 stub（web installer），断网必失败；780600 才是 62 MB 离线包 }
  Result[3].URL := 'https://go.microsoft.com/fwlink/?linkid=780600';
  Result[3].FileName := 'ndp462.exe';
  Result[3].SilentArgs := '/quiet /norestart /ceipconsent';
  Result[3].Category := '.NET Framework';
  Result[3].Is64BitOnly := False;
  Result[3].SizeMB := 62;

  Result[4].Name := '.NET Framework 4.7.2';
  Result[4].URL := 'https://go.microsoft.com/fwlink/?linkid=863265';
  Result[4].FileName := 'ndp472.exe';
  Result[4].SilentArgs := '/quiet /norestart /ceipconsent';
  Result[4].Category := '.NET Framework';
  Result[4].Is64BitOnly := False;
  Result[4].SizeMB := 75;

  Result[5].Name := '.NET Framework 4.8';
  Result[5].URL := 'https://go.microsoft.com/fwlink/?linkid=2088631';
  Result[5].FileName := 'ndp48.exe';
  Result[5].SilentArgs := '/quiet /norestart /ceipconsent';
  Result[5].Category := '.NET Framework';
  Result[5].Is64BitOnly := False;
  Result[5].SizeMB := 117;

  Result[6].Name := '.NET Framework 4.8.1';
  Result[6].URL := 'https://go.microsoft.com/fwlink/?linkid=2203305';
  Result[6].FileName := 'ndp481.exe';
  Result[6].SilentArgs := '/quiet /norestart /ceipconsent';
  Result[6].Category := '.NET Framework';
  Result[6].Is64BitOnly := False;
  Result[6].SizeMB := 120;

  // ========== .NET 现代运行时（.NET Core / .NET 5+ Desktop Runtime）==========
  Result[7].Name := '.NET Core 3.1 Desktop Runtime (x64)';
  Result[7].URL := 'https://aka.ms/dotnet-core/3.1/windowsdesktop-runtime-win-x64.exe';
  Result[7].FileName := 'dotnet31-desktop-x64.exe';
  Result[7].SilentArgs := '/install /quiet /norestart';
  Result[7].Category := '.NET Modern';
  Result[7].Is64BitOnly := True;
  Result[7].SizeMB := 55;

  Result[8].Name := '.NET Core 3.1 Desktop Runtime (x86)';
  Result[8].URL := 'https://aka.ms/dotnet-core/3.1/windowsdesktop-runtime-win-x86.exe';
  Result[8].FileName := 'dotnet31-desktop-x86.exe';
  Result[8].SilentArgs := '/install /quiet /norestart';
  Result[8].Category := '.NET Modern';
  Result[8].Is64BitOnly := False;
  Result[8].SizeMB := 50;

  Result[9].Name := '.NET 6.0 Desktop Runtime (x64) [LTS]';
  Result[9].URL := 'https://aka.ms/dotnet/6.0/windowsdesktop-runtime-win-x64.exe';
  Result[9].FileName := 'dotnet6-desktop-x64.exe';
  Result[9].SilentArgs := '/install /quiet /norestart';
  Result[9].Category := '.NET Modern';
  Result[9].Is64BitOnly := True;
  Result[9].SizeMB := 60;

  Result[10].Name := '.NET 6.0 Desktop Runtime (x86) [LTS]';
  Result[10].URL := 'https://aka.ms/dotnet/6.0/windowsdesktop-runtime-win-x86.exe';
  Result[10].FileName := 'dotnet6-desktop-x86.exe';
  Result[10].SilentArgs := '/install /quiet /norestart';
  Result[10].Category := '.NET Modern';
  Result[10].Is64BitOnly := False;
  Result[10].SizeMB := 55;

  Result[11].Name := '.NET 8.0 Desktop Runtime (x64) [LTS]';
  Result[11].URL := 'https://aka.ms/dotnet/8.0/windowsdesktop-runtime-win-x64.exe';
  Result[11].FileName := 'dotnet8-desktop-x64.exe';
  Result[11].SilentArgs := '/install /quiet /norestart';
  Result[11].Category := '.NET Modern';
  Result[11].Is64BitOnly := True;
  Result[11].SizeMB := 65;

  Result[12].Name := '.NET 8.0 Desktop Runtime (x86) [LTS]';
  Result[12].URL := 'https://aka.ms/dotnet/8.0/windowsdesktop-runtime-win-x86.exe';
  Result[12].FileName := 'dotnet8-desktop-x86.exe';
  Result[12].SilentArgs := '/install /quiet /norestart';
  Result[12].Category := '.NET Modern';
  Result[12].Is64BitOnly := False;
  Result[12].SizeMB := 60;

  Result[13].Name := '.NET 9.0 Desktop Runtime (x64) [最新]';
  Result[13].URL := 'https://aka.ms/dotnet/9.0/windowsdesktop-runtime-win-x64.exe';
  Result[13].FileName := 'dotnet9-desktop-x64.exe';
  Result[13].SilentArgs := '/install /quiet /norestart';
  Result[13].Category := '.NET Modern';
  Result[13].Is64BitOnly := True;
  Result[13].SizeMB := 70;

  Result[14].Name := '.NET 9.0 Desktop Runtime (x86) [最新]';
  Result[14].URL := 'https://aka.ms/dotnet/9.0/windowsdesktop-runtime-win-x86.exe';
  Result[14].FileName := 'dotnet9-desktop-x86.exe';
  Result[14].SilentArgs := '/install /quiet /norestart';
  Result[14].Category := '.NET Modern';
  Result[14].Is64BitOnly := False;
  Result[14].SizeMB := 65;

  // ========== VC++ Redistributable ==========
  Result[15].Name := 'VC++ 2005 SP1 (x86) [老程序用，易出错]';
  Result[15].URL := 'https://download.microsoft.com/download/8/B/4/8B42259F-5D70-43F4-AC2E-4B208FD8D66A/vcredist_x86.EXE';
  Result[15].FileName := 'vcredist_2005_x86.exe';
  Result[15].SilentArgs := '/Q';
  Result[15].Category := 'VC++ Redist';
  Result[15].Is64BitOnly := False;
  Result[15].SizeMB := 3;
  Result[15].DefaultSelected := False;

  Result[16].Name := 'VC++ 2005 SP1 (x64) [老程序用，易出错]';
  Result[16].URL := 'https://download.microsoft.com/download/8/B/4/8B42259F-5D70-43F4-AC2E-4B208FD8D66A/vcredist_x64.EXE';
  Result[16].FileName := 'vcredist_2005_x64.exe';
  Result[16].SilentArgs := '/Q';
  Result[16].Category := 'VC++ Redist';
  Result[16].Is64BitOnly := True;
  Result[16].SizeMB := 4;
  Result[16].DefaultSelected := False;

  Result[17].Name := 'VC++ 2008 SP1 (x86)';
  Result[17].URL := 'https://download.microsoft.com/download/5/D/8/5D8C65CB-C849-4025-8E95-C3966CAFD8AE/vcredist_x86.exe';
  Result[17].FileName := 'vcredist_2008_x86.exe';
  Result[17].SilentArgs := '/quiet /norestart';
  Result[17].Category := 'VC++ Redist';
  Result[17].Is64BitOnly := False;
  Result[17].SizeMB := 4;

  Result[18].Name := 'VC++ 2008 SP1 (x64)';
  Result[18].URL := 'https://download.microsoft.com/download/5/D/8/5D8C65CB-C849-4025-8E95-C3966CAFD8AE/vcredist_x64.exe';
  Result[18].FileName := 'vcredist_2008_x64.exe';
  Result[18].SilentArgs := '/quiet /norestart';
  Result[18].Category := 'VC++ Redist';
  Result[18].Is64BitOnly := True;
  Result[18].SizeMB := 5;

  Result[19].Name := 'VC++ 2010 SP1 (x86)';
  Result[19].URL := 'https://download.microsoft.com/download/1/6/5/165255E7-1014-4D0A-B094-B6A430A6BFFC/vcredist_x86.exe';
  Result[19].FileName := 'vcredist_2010_x86.exe';
  Result[19].SilentArgs := '/quiet /norestart';
  Result[19].Category := 'VC++ Redist';
  Result[19].Is64BitOnly := False;
  Result[19].SizeMB := 5;

  Result[20].Name := 'VC++ 2010 SP1 (x64)';
  Result[20].URL := 'https://download.microsoft.com/download/1/6/5/165255E7-1014-4D0A-B094-B6A430A6BFFC/vcredist_x64.exe';
  Result[20].FileName := 'vcredist_2010_x64.exe';
  Result[20].SilentArgs := '/quiet /norestart';
  Result[20].Category := 'VC++ Redist';
  Result[20].Is64BitOnly := True;
  Result[20].SizeMB := 6;

  Result[21].Name := 'VC++ 2012 Update 4 (x86)';
  Result[21].URL := 'https://download.microsoft.com/download/1/6/B/16B06F60-3B20-4FF2-B699-5E9B7962F9AE/VSU_4/vcredist_x86.exe';
  Result[21].FileName := 'vcredist_2012_x86.exe';
  Result[21].SilentArgs := '/quiet /norestart';
  Result[21].Category := 'VC++ Redist';
  Result[21].Is64BitOnly := False;
  Result[21].SizeMB := 6;

  Result[22].Name := 'VC++ 2012 Update 4 (x64)';
  Result[22].URL := 'https://download.microsoft.com/download/1/6/B/16B06F60-3B20-4FF2-B699-5E9B7962F9AE/VSU_4/vcredist_x64.exe';
  Result[22].FileName := 'vcredist_2012_x64.exe';
  Result[22].SilentArgs := '/quiet /norestart';
  Result[22].Category := 'VC++ Redist';
  Result[22].Is64BitOnly := True;
  Result[22].SizeMB := 7;

  Result[23].Name := 'VC++ 2013 Update 5 (x86)';
  Result[23].URL := 'https://download.microsoft.com/download/2/E/6/2E61CFA4-993B-4DD4-91DA-3737CD5CD6E3/vcredist_x86.exe';
  Result[23].FileName := 'vcredist_2013_x86.exe';
  Result[23].SilentArgs := '/quiet /norestart';
  Result[23].Category := 'VC++ Redist';
  Result[23].Is64BitOnly := False;
  Result[23].SizeMB := 6;

  Result[24].Name := 'VC++ 2013 Update 5 (x64)';
  Result[24].URL := 'https://download.microsoft.com/download/2/E/6/2E61CFA4-993B-4DD4-91DA-3737CD5CD6E3/vcredist_x64.exe';
  Result[24].FileName := 'vcredist_2013_x64.exe';
  Result[24].SilentArgs := '/quiet /norestart';
  Result[24].Category := 'VC++ Redist';
  Result[24].Is64BitOnly := True;
  Result[24].SizeMB := 7;

  Result[25].Name := 'VC++ 2015-2022 (x86)';
  Result[25].URL := 'https://aka.ms/vs/17/release/vc_redist.x86.exe';
  Result[25].FileName := 'vc_redist.x86.exe';
  Result[25].SilentArgs := '/quiet /norestart';
  Result[25].Category := 'VC++ Redist';
  Result[25].Is64BitOnly := False;
  Result[25].SizeMB := 14;

  Result[26].Name := 'VC++ 2015-2022 (x64)';
  Result[26].URL := 'https://aka.ms/vs/17/release/vc_redist.x64.exe';
  Result[26].FileName := 'vc_redist.x64.exe';
  Result[26].SilentArgs := '/quiet /norestart';
  Result[26].Category := 'VC++ Redist';
  Result[26].Is64BitOnly := True;
  Result[26].SizeMB := 25;

  // ========== Windows App Runtime ==========
  Result[27].Name := 'Windows App Runtime 1.5 (x64)';
  Result[27].URL := 'https://aka.ms/windowsappsdk/1.5/latest/windowsappruntimeinstall-x64.exe';
  Result[27].FileName := 'windowsappruntime.exe';
  Result[27].SilentArgs := '--quiet --norestart';
  Result[27].Category := 'Windows App Runtime';
  Result[27].Is64BitOnly := True;
  Result[27].SizeMB := 50;

  // ========== DirectX ==========
  Result[28].Name := 'DirectX 9.0c (June 2010)';
  Result[28].URL := 'https://download.microsoft.com/download/8/4/A/84A35BF1-DAFE-4AE8-82AF-AD2AE20B6B14/directx_Jun2010_redist.exe';
  Result[28].FileName := 'directx.exe';
  Result[28].SilentArgs := '/silent';
  Result[28].Category := 'DirectX';
  Result[28].Is64BitOnly := False;
  Result[28].SizeMB := 95;

  // ========== XNA Framework ==========
  Result[29].Name := 'XNA Framework 4.0 [老游戏用，链接可能失效]';
  Result[29].URL := 'https://download.microsoft.com/download/A/C/2/AC2C903B-E6B0-410E-B0A7-9787E0A0D06F/xnafx40_redist.msi';
  Result[29].FileName := 'xnafx40.msi';
  Result[29].SilentArgs := '/qn /norestart';
  Result[29].Category := 'Other';
  Result[29].Is64BitOnly := False;
  Result[29].SizeMB := 11;
  Result[29].DefaultSelected := False;

  // ========== .NET Core 运行时（非桌面，用于控制台/服务）==========
  Result[30].Name := '.NET 8.0 Runtime (x64) [LTS]';
  Result[30].URL := 'https://aka.ms/dotnet/8.0/dotnet-runtime-win-x64.exe';
  Result[30].FileName := 'dotnet8-runtime-x64.exe';
  Result[30].SilentArgs := '/install /quiet /norestart';
  Result[30].Category := '.NET Modern';
  Result[30].Is64BitOnly := True;
  Result[30].SizeMB := 30;

  Result[31].Name := '.NET 9.0 Runtime (x64) [最新]';
  Result[31].URL := 'https://aka.ms/dotnet/9.0/dotnet-runtime-win-x64.exe';
  Result[31].FileName := 'dotnet9-runtime-x64.exe';
  Result[31].SilentArgs := '/install /quiet /norestart';
  Result[31].Category := '.NET Modern';
  Result[31].Is64BitOnly := True;
  Result[31].SizeMB := 35;

  // ========== .NET 10（最新版本）==========
  Result[32].Name := '.NET 10.0 Desktop Runtime (x64) [最新]';
  Result[32].URL := 'https://aka.ms/dotnet/10.0/windowsdesktop-runtime-win-x64.exe';
  Result[32].FileName := 'dotnet10-desktop-x64.exe';
  Result[32].SilentArgs := '/install /quiet /norestart';
  Result[32].Category := '.NET Modern';
  Result[32].Is64BitOnly := True;
  Result[32].SizeMB := 75;

  Result[33].Name := '.NET 10.0 Desktop Runtime (x86) [最新]';
  Result[33].URL := 'https://aka.ms/dotnet/10.0/windowsdesktop-runtime-win-x86.exe';
  Result[33].FileName := 'dotnet10-desktop-x86.exe';
  Result[33].SilentArgs := '/install /quiet /norestart';
  Result[33].Category := '.NET Modern';
  Result[33].Is64BitOnly := False;
  Result[33].SizeMB := 70;

  Result[34].Name := '.NET 10.0 Runtime (x64) [最新]';
  Result[34].URL := 'https://aka.ms/dotnet/10.0/dotnet-runtime-win-x64.exe';
  Result[34].FileName := 'dotnet10-runtime-x64.exe';
  Result[34].SilentArgs := '/install /quiet /norestart';
  Result[34].Category := '.NET Modern';
  Result[34].Is64BitOnly := True;
  Result[34].SizeMB := 40;

  // ========== WebView2 Runtime（通用引导程序，自动检测x64/x86）==========
  Result[35].Name := 'WebView2 Runtime [Edge内核，自动检测x64/x86]';
  Result[35].URL := 'https://go.microsoft.com/fwlink/p/?LinkId=2124703';
  Result[35].FileName := 'webview2-setup.exe';
  Result[35].SilentArgs := '/silent /install';
  Result[35].Category := 'WebView2';
  Result[35].Is64BitOnly := False;
  Result[35].SizeMB := 2;

  // ========== .NET 5.0 / 7.0（均已 EOL，但 2021-2023 的桌面程序仍大量依赖）==========
  Result[36].Name := '.NET 5.0 Desktop Runtime (x64)';
  Result[36].URL := 'https://aka.ms/dotnet/5.0/windowsdesktop-runtime-win-x64.exe';
  Result[36].FileName := 'dotnet5-desktop-x64.exe';
  Result[36].SilentArgs := '/install /quiet /norestart';
  Result[36].Category := '.NET Modern';
  Result[36].Is64BitOnly := True;
  Result[36].SizeMB := 53;

  Result[37].Name := '.NET 5.0 Desktop Runtime (x86)';
  Result[37].URL := 'https://aka.ms/dotnet/5.0/windowsdesktop-runtime-win-x86.exe';
  Result[37].FileName := 'dotnet5-desktop-x86.exe';
  Result[37].SilentArgs := '/install /quiet /norestart';
  Result[37].Category := '.NET Modern';
  Result[37].Is64BitOnly := False;
  Result[37].SizeMB := 47;

  Result[38].Name := '.NET 7.0 Desktop Runtime (x64)';
  Result[38].URL := 'https://aka.ms/dotnet/7.0/windowsdesktop-runtime-win-x64.exe';
  Result[38].FileName := 'dotnet7-desktop-x64.exe';
  Result[38].SilentArgs := '/install /quiet /norestart';
  Result[38].Category := '.NET Modern';
  Result[38].Is64BitOnly := True;
  Result[38].SizeMB := 55;

  Result[39].Name := '.NET 7.0 Desktop Runtime (x86)';
  Result[39].URL := 'https://aka.ms/dotnet/7.0/windowsdesktop-runtime-win-x86.exe';
  Result[39].FileName := 'dotnet7-desktop-x86.exe';
  Result[39].SilentArgs := '/install /quiet /norestart';
  Result[39].Category := '.NET Modern';
  Result[39].Is64BitOnly := False;
  Result[39].SizeMB := 51;

  // ========== ARM64（Windows on ARM；只在 ARM64 系统上显示）==========
  Result[40].Name := '.NET 6.0 Desktop Runtime (ARM64) [LTS]';
  Result[40].URL := 'https://aka.ms/dotnet/6.0/windowsdesktop-runtime-win-arm64.exe';
  Result[40].FileName := 'dotnet6-desktop-arm64.exe';
  Result[40].SilentArgs := '/install /quiet /norestart';
  Result[40].Category := '.NET Modern';
  Result[40].Is64BitOnly := True;
  Result[40].SizeMB := 49;
  Result[40].Arch := 'arm64';

  Result[41].Name := '.NET 8.0 Desktop Runtime (ARM64) [LTS]';
  Result[41].URL := 'https://aka.ms/dotnet/8.0/windowsdesktop-runtime-win-arm64.exe';
  Result[41].FileName := 'dotnet8-desktop-arm64.exe';
  Result[41].SilentArgs := '/install /quiet /norestart';
  Result[41].Category := '.NET Modern';
  Result[41].Is64BitOnly := True;
  Result[41].SizeMB := 52;
  Result[41].Arch := 'arm64';

  Result[42].Name := '.NET 9.0 Desktop Runtime (ARM64)';
  Result[42].URL := 'https://aka.ms/dotnet/9.0/windowsdesktop-runtime-win-arm64.exe';
  Result[42].FileName := 'dotnet9-desktop-arm64.exe';
  Result[42].SilentArgs := '/install /quiet /norestart';
  Result[42].Category := '.NET Modern';
  Result[42].Is64BitOnly := True;
  Result[42].SizeMB := 54;
  Result[42].Arch := 'arm64';

  Result[43].Name := '.NET 10.0 Desktop Runtime (ARM64) [最新]';
  Result[43].URL := 'https://aka.ms/dotnet/10.0/windowsdesktop-runtime-win-arm64.exe';
  Result[43].FileName := 'dotnet10-desktop-arm64.exe';
  Result[43].SilentArgs := '/install /quiet /norestart';
  Result[43].Category := '.NET Modern';
  Result[43].Is64BitOnly := True;
  Result[43].SizeMB := 52;
  Result[43].Arch := 'arm64';

  Result[44].Name := 'VC++ 2015-2022 (ARM64)';
  Result[44].URL := 'https://aka.ms/vs/17/release/vc_redist.arm64.exe';
  Result[44].FileName := 'vc_redist.arm64.exe';
  Result[44].SilentArgs := '/install /quiet /norestart';
  Result[44].Category := 'VC++ Redist';
  Result[44].Is64BitOnly := True;
  Result[44].SizeMB := 11;
  Result[44].Arch := 'arm64';

  // 1.5 与 1.7 是 side-by-side 的两个运行时，保留 1.5 不冲突
  Result[45].Name := 'Windows App Runtime 1.7 (x64)';
  Result[45].URL := 'https://aka.ms/windowsappsdk/1.7/latest/windowsappruntimeinstall-x64.exe';
  Result[45].FileName := 'windowsappruntime17-x64.exe';
  Result[45].SilentArgs := '--quiet --norestart';
  Result[45].Category := 'Windows App Runtime';
  Result[45].Is64BitOnly := True;
  Result[45].SizeMB := 68;

  Result[46].Name := 'Windows App Runtime 1.7 (ARM64)';
  Result[46].URL := 'https://aka.ms/windowsappsdk/1.7/latest/windowsappruntimeinstall-arm64.exe';
  Result[46].FileName := 'windowsappruntime17-arm64.exe';
  Result[46].SilentArgs := '--quiet --norestart';
  Result[46].Category := 'Windows App Runtime';
  Result[46].Is64BitOnly := True;
  Result[46].SizeMB := 68;
  Result[46].Arch := 'arm64';

  // 批量设置默认勾选：先全部设为True，再把易出错的设为False
  for i := 0 to Length(Result) - 1 do
    Result[i].DefaultSelected := True;

  // 以下运行库默认不勾选（易出错或系统内置）
  for i := 0 to Length(Result) - 1 do
  begin
    if Result[i].Name.Contains('2005') or
       Result[i].Name.Contains('3.5 SP1') or
       Result[i].Name.Contains('XNA') then
      Result[i].DefaultSelected := False;
  end;
end;

type
  TIsWow64Process2Fn = function(hProcess: THandle; var ProcessMachine: WORD;
    var NativeMachine: WORD): BOOL; stdcall;

{ 本机原生架构。
  ⚠️ 本程序是 x64 的，在 ARM64 Windows 上走仿真运行：
  用 PROCESSOR_ARCHITECTURE 环境变量或 GetSystemInfo 都会看到 AMD64（= 进程架构），
  拿它判断会把 ARM64 机器误判成 x64，导致 ARM64 那几项永远不显示。
  IsWow64Process2 的 NativeMachine 才是真实机型。 }
function HostArchName: string;
const
  IMAGE_FILE_MACHINE_I386  = $014C;
  IMAGE_FILE_MACHINE_AMD64 = $8664;
  IMAGE_FILE_MACHINE_ARM64 = $AA64;
var
  Fn: TIsWow64Process2Fn;
  ProcMachine, NativeMachine: WORD;
  SI: SYSTEM_INFO;
begin
  Fn := nil;
  Pointer(Fn) := GetProcAddress(GetModuleHandle('kernel32.dll'),
    'IsWow64Process2');
  if Assigned(Fn) then
  begin
    ProcMachine := 0;
    NativeMachine := 0;
    if Fn(GetCurrentProcess, ProcMachine, NativeMachine) then
    begin
      case NativeMachine of
        IMAGE_FILE_MACHINE_ARM64: Exit('arm64');
        IMAGE_FILE_MACHINE_AMD64: Exit('x64');
        IMAGE_FILE_MACHINE_I386:  Exit('x86');
      end;
      Exit('unknown');
    end;
  end;
  { 兜底：Win10 1709 之前没有 IsWow64Process2 }
  GetNativeSystemInfo(@SI);
  case SI.wProcessorArchitecture of
    9:  Result := 'x64';
    0:  Result := 'x86';
    12: Result := 'arm64';
  else
    Result := 'unknown';
  end;
end;

function VisibleOnHost(const AItem: TRuntimeItem; AIs64: Boolean): Boolean;
var
  Host: string;
begin
  if AItem.Is64BitOnly and not AIs64 then Exit(False);
  if (AItem.Arch = '') or (AItem.Arch = 'any') then Exit(True);
  Host := HostArchName;
  Result := AItem.Arch = Host;
end;

end.
