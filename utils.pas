unit utils;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Process, FileUtil, Windows;

function IsAdmin: Boolean;
procedure RunAsAdmin;
procedure InstallSilent(const FileName, Args: string);
procedure InstallDirectX(const FileName: string);
function FormatSize(KB: Int64): string;
function GetTempDir: string;

implementation

function IsAdmin: Boolean;
var
  Process: TProcess;
begin
  Result := False;
  {$IFDEF WINDOWS}
  Process := TProcess.Create(nil);
  try
    Process.Executable := 'net';
    Process.Parameters.Add('session');
    Process.Options := [poWaitOnExit, poNoConsole];
    try
      Process.Execute;
      Result := Process.ExitStatus = 0;
    except
      Result := False;
    end;
  finally
    Process.Free;
  end;
  {$ENDIF}
end;

procedure RunAsAdmin;
var
  Process: TProcess;
begin
  {$IFDEF WINDOWS}
  Process := TProcess.Create(nil);
  try
    Process.Executable := 'powershell';
    Process.Parameters.Add('-Command');
    Process.Parameters.Add('Start-Process -FilePath "' + ParamStr(0) + '" -Verb RunAs');
    Process.Options := [poWaitOnExit, poNoConsole];
    Process.Execute;
  finally
    Process.Free;
  end;
  Halt(0);
  {$ENDIF}
end;

procedure InstallSilent(const FileName, Args: string);
var
  Ext: string;
  CmdLine: WideString;
  StartInfo: TStartupInfoW;
  ProcInfo: TProcessInformation;
  CmdBuf: array[0..4095] of WideChar;
begin
  Ext := LowerCase(ExtractFileExt(FileName));

  // MSI文件需要用msiexec运行
  if Ext = '.msi' then
  begin
    CmdLine := 'msiexec.exe /i "' + WideString(FileName) + '" ' + WideString(Args);
  end
  else
  begin
    // EXE文件直接运行
    CmdLine := '"' + WideString(FileName) + '" ' + WideString(Args);
  end;

  // 复制到可修改的缓冲区
  StrPCopy(CmdBuf, CmdLine);

  // 用CreateProcessW运行，隐藏窗口，等待完成
  FillChar(StartInfo, SizeOf(StartInfo), 0);
  StartInfo.cb := SizeOf(StartInfo);
  StartInfo.dwFlags := STARTF_USESHOWWINDOW;
  StartInfo.wShowWindow := SW_HIDE;

  if CreateProcessW(nil, CmdBuf, nil, nil, False,
    CREATE_NO_WINDOW or NORMAL_PRIORITY_CLASS, nil, nil, StartInfo, ProcInfo) then
  begin
    // 等待安装完成，最多10分钟，超时则杀掉进程
    if WaitForSingleObject(ProcInfo.hProcess, 10 * 60 * 1000) = WAIT_TIMEOUT then
    begin
      TerminateProcess(ProcInfo.hProcess, 1);
      CloseHandle(ProcInfo.hThread);
      CloseHandle(ProcInfo.hProcess);
      raise Exception.Create('安装超时（超过10分钟），已跳过');
    end;
    CloseHandle(ProcInfo.hThread);
    CloseHandle(ProcInfo.hProcess);
  end
  else
  begin
    // CreateProcess失败，用ShellExecute提权运行
    ShellExecuteW(0, 'runas', PWideChar(WideString(FileName)),
      PWideChar(WideString(Args)), nil, SW_HIDE);
    // ShellExecute不等待完成，简单等待
    Sleep(5000);
  end;
end;

procedure InstallDirectX(const FileName: string);
var
  ExtractDir: string;
  CmdLine: WideString;
  StartInfo: TStartupInfoW;
  ProcInfo: TProcessInformation;
  CmdBuf: array[0..4095] of WideChar;
  DXSetupPath: string;
begin
  // 创建临时解压目录
  ExtractDir := SysUtils.GetTempDir + 'DXRedist_' + IntToStr(GetCurrentProcessId) + '\';
  ForceDirectories(ExtractDir);

  try
    // 第一步：静默解压 directx_Jun2010_redist.exe
    // 参数：/Q 静默解压，/T:<path> 指定解压目录
    CmdLine := '"' + WideString(FileName) + '" /Q /T:' + WideString(ExtractDir);
    StrPCopy(CmdBuf, CmdLine);

    FillChar(StartInfo, SizeOf(StartInfo), 0);
    StartInfo.cb := SizeOf(StartInfo);
    StartInfo.dwFlags := STARTF_USESHOWWINDOW;
    StartInfo.wShowWindow := SW_HIDE;

    if CreateProcessW(nil, CmdBuf, nil, nil, False,
      CREATE_NO_WINDOW or NORMAL_PRIORITY_CLASS, nil, nil, StartInfo, ProcInfo) then
    begin
      // 等待解压完成，最多5分钟
      if WaitForSingleObject(ProcInfo.hProcess, 5 * 60 * 1000) = WAIT_TIMEOUT then
      begin
        TerminateProcess(ProcInfo.hProcess, 1);
        raise Exception.Create('DirectX解压超时');
      end;
      CloseHandle(ProcInfo.hThread);
      CloseHandle(ProcInfo.hProcess);
    end
    else
      raise Exception.Create('DirectX解压失败');

    // 第二步：运行 DXSETUP.exe /silent 安装
    DXSetupPath := ExtractDir + 'DXSETUP.exe';
    if not FileExists(DXSetupPath) then
      raise Exception.Create('DXSETUP.exe not found after extraction');

    CmdLine := '"' + WideString(DXSetupPath) + '" /silent';
    StrPCopy(CmdBuf, CmdLine);

    FillChar(StartInfo, SizeOf(StartInfo), 0);
    StartInfo.cb := SizeOf(StartInfo);
    StartInfo.dwFlags := STARTF_USESHOWWINDOW;
    StartInfo.wShowWindow := SW_HIDE;

    if CreateProcessW(nil, CmdBuf, nil, nil, False,
      CREATE_NO_WINDOW or NORMAL_PRIORITY_CLASS, nil, nil, StartInfo, ProcInfo) then
    begin
      // 等待安装完成，最多10分钟
      if WaitForSingleObject(ProcInfo.hProcess, 10 * 60 * 1000) = WAIT_TIMEOUT then
      begin
        TerminateProcess(ProcInfo.hProcess, 1);
        raise Exception.Create('DirectX安装超时');
      end;
      CloseHandle(ProcInfo.hThread);
      CloseHandle(ProcInfo.hProcess);
    end
    else
      raise Exception.Create('DirectX安装启动失败');

  finally
    // 清理临时解压目录
    try
      DeleteDirectory(ExtractDir, False);
    except
    end;
  end;
end;

function FormatSize(KB: Int64): string;
begin
  if KB >= 1048576 then
    Result := Format('%.2f GB', [KB / 1048576])
  else if KB >= 1024 then
    Result := Format('%.2f MB', [KB / 1024])
  else
    Result := Format('%d KB', [KB]);
end;

function GetTempDir: string;
begin
  Result := SysUtils.GetTempDir + 'FullWinRT' + DirectorySeparator;
end;

end.
