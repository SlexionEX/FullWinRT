program FullWinRT;

{$mode objfpc}{$H+}
{$apptype gui}  // 强制GUI子系统，不显示控制台窗口

uses
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  Interfaces, // this includes the LCL widgetset
  Forms, Windows, main, runtimes, downloadthread, utils
  { you can add units after this };

{$R *.res}
{$R logo.rc}  // 应用程序图标

// Per-Monitor V2 高DPI支持（Windows 10 1703+）
const
  DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = -4;

function SetProcessDpiAwarenessContext(value: Pointer): BOOL; stdcall; external 'user32.dll' name 'SetProcessDpiAwarenessContext';
function SetProcessDPIAware: BOOL; stdcall; external 'user32.dll' name 'SetProcessDPIAware';

var
  WinMajor, WinMinor, WinBuild: DWORD;

begin
  // 获取Windows版本
  WinMajor := 10; // 默认按Win10处理
  try
    // 优先使用Per-Monitor V2（Win10 1703+）
    if not SetProcessDpiAwarenessContext(Pointer(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2)) then
    begin
      // 失败则回退到基础DPI Aware
      SetProcessDPIAware;
    end;
  except
    // 老系统不支持Per-Monitor V2，用基础模式
    SetProcessDPIAware;
  end;

  RequireDerivedFormResource := True;
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
