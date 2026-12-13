unit main;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ComCtrls, CheckLst, ExtCtrls, Spin, Math, FileUtil, Interfaces, Process,
  Menus, IniFiles,
  downloadthread, runtimes, utils;

type
  TIntegerArray = array of Integer;

  { TMainForm }

  TMainForm = class(TForm)
    btnCancel: TButton;
    btnSelectAll: TButton;
    btnStart: TButton;
    clbRuntimes: TCheckListBox;
    gbSettings: TGroupBox;
    lblConcurrency: TLabel;
    lblStatus: TLabel;
    lblTitle: TLabel;
    lblTotalSize: TLabel;
    MainMenu1: TMainMenu;
    memLog: TMemo;
    mnuFile: TMenuItem;
    mnuExportLog: TMenuItem;
    mnuExportCmd: TMenuItem;
    mnuSep1: TMenuItem;
    mnuExit: TMenuItem;
    mnuTools: TMenuItem;
    mnuOptions: TMenuItem;
    numConcurrency: TSpinEdit;
    ProgressBar1: TProgressBar;
    pnlBottom: TPanel;
    pnlTop: TPanel;
    Splitter1: TSplitter;
    procedure btnCancelClick(Sender: TObject);
    procedure btnSelectAllClick(Sender: TObject);
    procedure btnStartClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure MenuExitClick(Sender: TObject);
    procedure MenuExportLogClick(Sender: TObject);
    procedure MenuExportCmdClick(Sender: TObject);
    procedure MenuOptionsClick(Sender: TObject);
  private
    FAllRuntimes: TRuntimeArray;
    FDownloadThreads: array of TDownloadThread;
    FInstallThread: TThread;
    FTempDir: string;
    { 离线载荷目录：exe 同级的 payload\。存在同名文件时直接复制，不再联网下载 }
    FLocalPayloadDir: string;
    FIsDownloading: Boolean;
    FIsInstalling: Boolean;
    FCancelled: Boolean;
    FCompletedCount: Integer;
    FTotalSelected: Integer;
    FDeveloperMode: Boolean;
    procedure Log(const Msg: string);
    procedure UpdateTotalSize;
    procedure OnDownloadProgress(Sender: TObject; Percent: Integer;
      DownloadedKB, TotalKB: Int64);
    procedure StartDownloads;
    { 若 payload\ 下已有该运行时，复制到临时目录并返回 True（不再下载） }
    function TryUseLocalPayload(RTIdx: Integer): Boolean;
    procedure StartInstall;
    procedure OnInstallComplete(Sender: TObject);
    function GetSelectedIndices: TIntegerArray;
    procedure LoadSettings;
    procedure SaveSettings;
    procedure UpdateDeveloperMode;
  public

  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

procedure KillProcessTree(const ExeName: string);
var
  P: TProcess;
begin
  P := TProcess.Create(nil);
  try
    P.Executable := 'taskkill.exe';
    P.Parameters.Add('/F');
    P.Parameters.Add('/IM');
    P.Parameters.Add(ExeName);
    P.Parameters.Add('/T');
    P.Options := [poWaitOnExit, poNoConsole];
    try
      P.Execute;
    except
    end;
  finally
    P.Free;
  end;
end;

type
  TInstallThread = class(TThread)
  private
    FForm: TMainForm;
    FSelected: TIntegerArray;
    FCurrentIdx: Integer;
    FCurrentName: string;
    FLogMsg: string;
    FProgress: Integer;
    FTotal: Integer;
    procedure UpdateUI;
    procedure LogMsg;
  protected
    procedure Execute; override;
  public
    constructor Create(AForm: TMainForm; ASelected: TIntegerArray);
  end;

constructor TInstallThread.Create(AForm: TMainForm; ASelected: TIntegerArray);
begin
  inherited Create(True);
  FForm := AForm;
  FSelected := ASelected;
  FTotal := Length(ASelected);
  FreeOnTerminate := True;
end;

procedure TInstallThread.UpdateUI;
begin
  if Assigned(FForm) then
  begin
    FForm.lblStatus.Caption := Format('安装中: %s (%d/%d)',
      [FCurrentName, FCurrentIdx + 1, FTotal]);
    FForm.ProgressBar1.Position := FProgress;
  end;
end;

procedure TInstallThread.LogMsg;
begin
  if Assigned(FForm) then
    FForm.Log(FLogMsg);
end;

procedure TInstallThread.Execute;
var
  i, RTIdx: Integer;
  FilePath: string;
begin
  for i := 0 to FTotal - 1 do
  begin
    if Terminated then Break;

    RTIdx := FSelected[i];
    FCurrentIdx := i;
    FCurrentName := FForm.FAllRuntimes[RTIdx].Name;
    FProgress := i;
    Synchronize(@UpdateUI);

    FilePath := FForm.FTempDir + FForm.FAllRuntimes[RTIdx].FileName;

    if FileExists(FilePath) then
    begin
      FLogMsg := Format('安装: %s', [FCurrentName]);
      Synchronize(@LogMsg);

      if FForm.FDeveloperMode then
      begin
        if FForm.FAllRuntimes[RTIdx].Category = 'DirectX' then
          FLogMsg := '  [开发者] 安装方式: DirectX特殊流程（先解压再安装）'
        else
          FLogMsg := Format('  [开发者] 命令行: "%s" %s', [FilePath, FForm.FAllRuntimes[RTIdx].SilentArgs]);
        Synchronize(@LogMsg);
      end;

      try
        // DirectX需要特殊处理：先解压再安装
        if FForm.FAllRuntimes[RTIdx].Category = 'DirectX' then
          InstallDirectX(FilePath)
        else
          InstallSilent(FilePath, FForm.FAllRuntimes[RTIdx].SilentArgs);
        FLogMsg := Format('[OK] 安装完成: %s', [FCurrentName]);
      except
        on E: Exception do
          FLogMsg := Format('[FAIL] 安装失败: %s - %s', [FCurrentName, E.Message]);
      end;
      Synchronize(@LogMsg);
    end
    else
    begin
      FLogMsg := Format('[SKIP] 跳过(文件不存在): %s', [FCurrentName]);
      Synchronize(@LogMsg);
    end;
  end;

  FProgress := FTotal;
  Synchronize(@UpdateUI);
end;

{ TMainForm }

procedure TMainForm.FormCreate(Sender: TObject);
var
  i: Integer;
  Is64: Boolean;
begin
  // 启用LCL高DPI缩放支持
  Application.Scaled := True;
  Self.AutoScroll := True;

  // 加载设置
  LoadSettings;

  // 创建菜单栏
  MainMenu1 := TMainMenu.Create(Self);
  MainMenu1.Parent := Self;

  // 文件菜单
  mnuFile := TMenuItem.Create(Self);
  mnuFile.Caption := '文件(&F)';
  MainMenu1.Items.Add(mnuFile);

  mnuExportLog := TMenuItem.Create(Self);
  mnuExportLog.Caption := '导出日志(&L)';
  mnuExportLog.OnClick := @MenuExportLogClick;
  mnuFile.Add(mnuExportLog);

  mnuExportCmd := TMenuItem.Create(Self);
  mnuExportCmd.Caption := '导出安装命令(&C)';
  mnuExportCmd.OnClick := @MenuExportCmdClick;
  mnuFile.Add(mnuExportCmd);

  mnuSep1 := TMenuItem.Create(Self);
  mnuSep1.Caption := '-';
  mnuFile.Add(mnuSep1);

  mnuExit := TMenuItem.Create(Self);
  mnuExit.Caption := '退出(&X)';
  mnuExit.OnClick := @MenuExitClick;
  mnuFile.Add(mnuExit);

  // 工具菜单
  mnuTools := TMenuItem.Create(Self);
  mnuTools.Caption := '工具(&T)';
  MainMenu1.Items.Add(mnuTools);

  mnuOptions := TMenuItem.Create(Self);
  mnuOptions.Caption := '选项';
  mnuOptions.OnClick := @MenuOptionsClick;
  mnuTools.Add(mnuOptions);

  Self.Menu := MainMenu1;

  // ===== 普通默认配色 =====
  Self.Color := clBtnFace;
  Self.Font.Color := clBlack;
  Self.Font.Name := 'Microsoft YaHei UI';
  Self.Font.Size := 10;

  pnlTop.Color := clBtnFace;
  pnlBottom.Color := clBtnFace;
  gbSettings.Color := clBtnFace;

  lblTitle.Font.Size := 18;
  lblTitle.Font.Style := [fsBold];
  lblTitle.Font.Color := clBlack;
  lblTitle.Caption := 'Slexion FullWinRT - 运行库下载安装器';

  lblStatus.Font.Color := clGreen;
  lblStatus.Caption := '就绪';

  clbRuntimes.Color := clWindow;
  clbRuntimes.Font.Color := clBlack;
  clbRuntimes.BorderStyle := bsSingle;

  memLog.Color := clWindow;
  memLog.Font.Color := clBlack;
  memLog.Font.Name := 'Consolas';
  memLog.Font.Size := 9;

  btnStart.Color := clBtnFace;
  btnStart.Font.Color := clBlack;
  btnStart.Font.Style := [fsBold];
  btnStart.Caption := '开始下载并安装';

  btnSelectAll.Color := clBtnFace;
  btnSelectAll.Font.Color := clBlack;
  btnSelectAll.Caption := '全选/反选';

  btnCancel.Color := clBtnFace;
  btnCancel.Font.Color := clBlack;
  btnCancel.Caption := '取消';
  btnCancel.Enabled := False;

  numConcurrency.MinValue := 1;
  numConcurrency.MaxValue := 10;
  numConcurrency.Value := 3;
  numConcurrency.Color := clWindow;
  numConcurrency.Font.Color := clBlack;

  ProgressBar1.Color := clBtnFace;

  gbSettings.ParentFont := True;
  lblConcurrency.ParentFont := True;
  lblTotalSize.ParentFont := True;

  if not IsAdmin then
  begin
    if MessageDlg('安装运行库需要管理员权限，是否以管理员身份重新启动？',
      mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      RunAsAdmin;
    end;
  end;

  FTempDir := GetTempDir;
  ForceDirectories(FTempDir);

  { 离线载荷目录：与 exe 同级的 payload\。
    有就全本地复制，没有就退回原来的联网下载 —— 两种形态共用同一个 exe。 }
  FLocalPayloadDir := IncludeTrailingPathDelimiter(
    ExtractFilePath(ExpandFileName(ParamStr(0)))) + 'payload';

  FIsDownloading := False;
  FCancelled := False;

  FAllRuntimes := GetAllRuntimes;
  Is64 := {$IFDEF WIN64}True{$ELSE}False{$ENDIF};

  clbRuntimes.Items.Clear;
  for i := 0 to High(FAllRuntimes) do
  begin
    if not VisibleOnHost(FAllRuntimes[i], Is64) then Continue;
    clbRuntimes.Items.Add(Format('[%s] %s (~%dMB)',
      [FAllRuntimes[i].Category, FAllRuntimes[i].Name, FAllRuntimes[i].SizeMB]));
    clbRuntimes.Checked[clbRuntimes.Items.Count - 1] := FAllRuntimes[i].DefaultSelected;
  end;

  UpdateTotalSize;
  Log('FullWinRT v1.1 已启动');
  Log('主机架构: ' + HostArchName + '（ARM64 专属项按此过滤）');
  Log('临时目录: ' + FTempDir);
  if DirectoryExists(FLocalPayloadDir) then
    Log('离线载荷: ' + FLocalPayloadDir + '（命中则不再联网下载）')
  else
    Log('离线载荷: 未找到 payload 目录，将联网下载');
  Log('共加载 ' + IntToStr(clbRuntimes.Items.Count) + ' 个运行库');
  UpdateDeveloperMode;
end;

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: boolean);
var
  i: Integer;
begin
  if FIsDownloading or FIsInstalling then
  begin
    if MessageDlg('正在下载/安装中，确定要退出吗？', mtConfirmation, [mbYes, mbNo], 0) = mrNo then
    begin
      CanClose := False;
      Exit;
    end;
    FCancelled := True;

    // 终止下载线程
    for i := 0 to High(FDownloadThreads) do
    begin
      if Assigned(FDownloadThreads[i]) then
      begin
        FDownloadThreads[i].Terminate;
      end;
    end;

    // 终止安装线程
    if Assigned(FInstallThread) then
    begin
      FInstallThread.Terminate;
      // 等待安装线程结束，最多等3秒
      try
        FInstallThread.WaitFor;
      except
      end;
    end;

    // 杀掉所有msiexec和安装子进程
    try
      KillProcessTree('msiexec.exe');
      KillProcessTree('vcredist_x86.exe');
      KillProcessTree('vcredist_x64.exe');
      KillProcessTree('dotnetfx35.exe');
      KillProcessTree('dotnetfx40.exe');
      KillProcessTree('DXSETUP.exe');
    except
    end;

    // 重置状态
    FIsDownloading := False;
    FIsInstalling := False;

    // 等待一下让资源释放
    Sleep(300);
  end;
  CanClose := True;
end;

procedure TMainForm.btnSelectAllClick(Sender: TObject);
var
  i: Integer;
  AllChecked: Boolean;
begin
  AllChecked := True;
  for i := 0 to clbRuntimes.Items.Count - 1 do
    if not clbRuntimes.Checked[i] then
    begin
      AllChecked := False;
      Break;
    end;

  for i := 0 to clbRuntimes.Items.Count - 1 do
    clbRuntimes.Checked[i] := not AllChecked;

  UpdateTotalSize;
end;

procedure TMainForm.btnCancelClick(Sender: TObject);
var
  i: Integer;
begin
  if MessageDlg('确定要取消下载吗？', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    FCancelled := True;
    for i := 0 to High(FDownloadThreads) do
      if Assigned(FDownloadThreads[i]) then
        FDownloadThreads[i].Cancel;
    Log('用户取消下载...');
  end;
end;

procedure TMainForm.btnStartClick(Sender: TObject);
var
  Selected: TIntegerArray;
begin
  Selected := GetSelectedIndices;
  if Length(Selected) = 0 then
  begin
    ShowMessage('请至少选择一个运行库！');
      Exit;
  end;

  FTotalSelected := Length(Selected);

  FIsDownloading := True;
  FCancelled := False;
  FCompletedCount := 0;

  btnStart.Enabled := False;
  btnSelectAll.Enabled := False;
  btnCancel.Enabled := True;
  numConcurrency.Enabled := False;
  clbRuntimes.Enabled := False;

  ProgressBar1.Max := 100;
  ProgressBar1.Position := 0;

  Log('========== 开始下载 ==========');
  Log(Format('共选择 %d 个运行库，并发数: %d', [FTotalSelected, numConcurrency.Value]));

  StartDownloads;
end;

procedure TMainForm.Log(const Msg: string);
begin
  memLog.Lines.Add(FormatDateTime('hh:nn:ss', Now) + ' | ' + Msg);
  memLog.SelStart := Length(memLog.Text);
  memLog.SelLength := 0;
end;

procedure TMainForm.UpdateTotalSize;
var
  i, TotalMB, DisplayIdx: Integer;
  Is64: Boolean;
begin
  TotalMB := 0;
  Is64 := {$IFDEF WIN64}True{$ELSE}False{$ENDIF};
  DisplayIdx := 0;
  for i := 0 to High(FAllRuntimes) do
  begin
    if not VisibleOnHost(FAllRuntimes[i], Is64) then Continue;
    if clbRuntimes.Checked[DisplayIdx] then
      TotalMB := TotalMB + FAllRuntimes[i].SizeMB;
    Inc(DisplayIdx);
  end;
  lblTotalSize.Caption := Format('总大小: ~%d MB (%d 个已选)', [TotalMB, clbRuntimes.Items.Count]);
end;

procedure TMainForm.OnDownloadProgress(Sender: TObject; Percent: Integer;
  DownloadedKB, TotalKB: Int64);
var
  TotalPercent: Double;
  i: Integer;
begin
  TotalPercent := 0;
  for i := 0 to High(FDownloadThreads) do
  begin
    if Assigned(FDownloadThreads[i]) then
      TotalPercent := TotalPercent + FDownloadThreads[i].Percent;
  end;
  TotalPercent := TotalPercent / FTotalSelected;

  ProgressBar1.Position := Trunc(TotalPercent);
  lblStatus.Caption := Format('下载中... 总进度: %.0f%% | 当前: %d%% (%s)',
    [TotalPercent, Percent, FormatSize(DownloadedKB)]);
end;

function TMainForm.GetSelectedIndices: TIntegerArray;
var
  i, DisplayIdx, Count: Integer;
  Is64: Boolean;
begin
  SetLength(Result, 0);
  Count := 0;
  Is64 := {$IFDEF WIN64}True{$ELSE}False{$ENDIF};
  DisplayIdx := 0;
  for i := 0 to High(FAllRuntimes) do
  begin
    if not VisibleOnHost(FAllRuntimes[i], Is64) then Continue;
    if clbRuntimes.Checked[DisplayIdx] then
    begin
      Inc(Count);
      SetLength(Result, Count);
      Result[Count - 1] := i;
    end;
    Inc(DisplayIdx);
  end;
end;

function TMainForm.TryUseLocalPayload(RTIdx: Integer): Boolean;
var
  Src, Dst: string;
begin
  Result := False;
  Src := FLocalPayloadDir + FAllRuntimes[RTIdx].FileName;
  if not FileExists(Src) then Exit;

  Dst := FTempDir + FAllRuntimes[RTIdx].FileName;
  if not CopyFile(Src, Dst, False) then
  begin
    Log(Format('[WARN] 离线载荷复制失败，改走联网下载: %s',
      [FAllRuntimes[RTIdx].Name]));
    Exit;
  end;

  Log(Format('[本地] 命中离线载荷: %s', [FAllRuntimes[RTIdx].Name]));
  if FDeveloperMode then
  begin
    Log('  [开发者] 源文件: ' + Src);
    Log('  [开发者] 已复制到: ' + Dst);
  end;
  Result := True;
end;

procedure TMainForm.StartDownloads;
var
  Selected: TIntegerArray;
  NeedSelected: TIntegerArray;
  i, Concurrency, ActiveThreads, NextIndex: Integer;
  AllDone: Boolean;
  RTIdx: Integer;
begin
  Selected := GetSelectedIndices;
  FTotalSelected := Length(Selected);
  Concurrency := numConcurrency.Value;

  { 离线预放：payload\ 里有的先复制到临时目录，剩下的才排队下载。
    这样同一个 exe 既能离线跑（带 payload），也能联网跑（不带）。 }
  if Length(Selected) > 0 then
  begin
    SetLength(NeedSelected, 0);
    for i := 0 to High(Selected) do
    begin
      if TryUseLocalPayload(Selected[i]) then
        Inc(FCompletedCount)
      else
      begin
        SetLength(NeedSelected, Length(NeedSelected) + 1);
        NeedSelected[High(NeedSelected)] := Selected[i];
      end;
    end;
    Log(Format('离线载荷命中 %d 个 / 仍需联网下载 %d 个',
      [FCompletedCount, Length(NeedSelected)]));
    Selected := NeedSelected;
  end;

  SetLength(FDownloadThreads, Length(Selected));
  for i := 0 to High(FDownloadThreads) do
    FDownloadThreads[i] := nil;

  NextIndex := 0;

  for i := 0 to Min(Concurrency - 1, Length(Selected) - 1) do
  begin
    RTIdx := Selected[i];
    FDownloadThreads[i] := TDownloadThread.Create(
      FAllRuntimes[RTIdx].URL,
      FTempDir + FAllRuntimes[RTIdx].FileName);
    FDownloadThreads[i].OnProgress := @OnDownloadProgress;
    FDownloadThreads[i].Start;
    Log(Format('开始下载: %s', [FAllRuntimes[RTIdx].Name]));
    if FDeveloperMode then
    begin
      Log(Format('  [开发者] URL: %s', [FAllRuntimes[RTIdx].URL]));
      Log(Format('  [开发者] 保存路径: %s', [FTempDir + FAllRuntimes[RTIdx].FileName]));
    end;
    NextIndex := i + 1;
  end;

  repeat
    Application.ProcessMessages;
    Sleep(100);

    if FCancelled then Break;

    ActiveThreads := 0;
    for i := 0 to High(FDownloadThreads) do
    begin
      if Assigned(FDownloadThreads[i]) then
      begin
        if FDownloadThreads[i].Finished then
        begin
          if FDownloadThreads[i].Status = dsCompleted then
          begin
            Inc(FCompletedCount);
            Log(Format('[OK] 下载完成: %s (%d/%d)',
              [FAllRuntimes[Selected[i]].Name, FCompletedCount, FTotalSelected]));
            if FDeveloperMode then
            begin
              Log(Format('  [开发者] 文件大小: %s', [FormatSize(FDownloadThreads[i].DownloadedKB)]));
              Log(Format('  [开发者] 文件路径: %s', [FTempDir + FAllRuntimes[Selected[i]].FileName]));
            end;
          end
          else if FDownloadThreads[i].Status = dsFailed then
          begin
            Log(Format('[FAIL] 下载失败: %s - %s',
              [FAllRuntimes[Selected[i]].Name, FDownloadThreads[i].ErrorMessage]));
          end;
          FDownloadThreads[i].Free;
          FDownloadThreads[i] := nil;

          if NextIndex < Length(Selected) then
          begin
            RTIdx := Selected[NextIndex];
            FDownloadThreads[NextIndex] := TDownloadThread.Create(
              FAllRuntimes[RTIdx].URL,
              FTempDir + FAllRuntimes[RTIdx].FileName);
            FDownloadThreads[NextIndex].OnProgress := @OnDownloadProgress;
            FDownloadThreads[NextIndex].Start;
            Log(Format('开始下载: %s', [FAllRuntimes[RTIdx].Name]));
            if FDeveloperMode then
            begin
              Log(Format('  [开发者] URL: %s', [FAllRuntimes[RTIdx].URL]));
              Log(Format('  [开发者] 保存路径: %s', [FTempDir + FAllRuntimes[RTIdx].FileName]));
            end;
            Inc(NextIndex);
          end;
        end
        else
        begin
          Inc(ActiveThreads);
        end;
      end;
    end;

    AllDone := (ActiveThreads = 0) and (NextIndex >= Length(Selected));
  until AllDone or FCancelled;

  for i := 0 to High(FDownloadThreads) do
  begin
    if Assigned(FDownloadThreads[i]) then
    begin
      FDownloadThreads[i].WaitFor;
      FDownloadThreads[i].Free;
      FDownloadThreads[i] := nil;
    end;
  end;


  if FCancelled then
  begin
    Log('下载已取消');
    lblStatus.Caption := '已取消';
  end
  else
  begin
    Log('========== 全部下载完成 ==========');
    ProgressBar1.Position := 100;
    lblStatus.Caption := '下载完成，开始安装...';
    Log('开始顺序安装...');
    FIsDownloading := False; // 下载完成，重置状态
    StartInstall;
    Exit; // 安装线程完成后才恢复按钮
  end;

  FIsDownloading := False;
  btnStart.Enabled := True;
  btnSelectAll.Enabled := True;
  btnCancel.Enabled := False;
  numConcurrency.Enabled := True;
  clbRuntimes.Enabled := True;
end;

procedure TMainForm.StartInstall;
var
  Selected: TIntegerArray;
begin
  Selected := GetSelectedIndices;
  if Length(Selected) = 0 then
  begin
    Log('没有选择任何运行库');
    Exit;
  end;

  FIsInstalling := True;
  ProgressBar1.Max := Length(Selected);
  ProgressBar1.Position := 0;

  FInstallThread := TInstallThread.Create(Self, Selected);
  FInstallThread.OnTerminate := @OnInstallComplete;
  FInstallThread.Start;
end;

procedure TMainForm.OnInstallComplete(Sender: TObject);
begin
  FIsInstalling := False;
  Log('========== 全部完成 ==========');
  lblStatus.Caption := '全部完成！建议重启电脑';

  try
    DeleteDirectory(FTempDir, False);
    Log('临时文件已清理');
  except
  end;

  btnStart.Enabled := True;
  btnSelectAll.Enabled := True;
  btnCancel.Enabled := False;
  numConcurrency.Enabled := True;
  clbRuntimes.Enabled := True;

  ShowMessage('所有运行库下载安装完成！' + #13#10#13#10 + '建议重启电脑以使所有运行库生效。');
end;

procedure TMainForm.MenuExitClick(Sender: TObject);
begin
  Close;
end;

procedure TMainForm.MenuExportLogClick(Sender: TObject);
var
  SaveDlg: TSaveDialog;
  LogText: string;
begin
  SaveDlg := TSaveDialog.Create(nil);
  try
    SaveDlg.Filter := '文本文件 (*.txt)|*.txt|所有文件 (*.*)|*.*';
    SaveDlg.FileName := 'FullWinRT_log_' + FormatDateTime('yyyymmdd_hhnnss', Now) + '.txt';
    SaveDlg.Title := '导出日志';
    if SaveDlg.Execute then
    begin
      LogText := memLog.Text;
      with TStringList.Create do
      try
        Text := LogText;
        SaveToFile(SaveDlg.FileName);
      finally
        Free;
      end;
      Log('日志已导出到: ' + SaveDlg.FileName);
      ShowMessage('日志导出成功！' + #13#10 + SaveDlg.FileName);
    end;
  finally
    SaveDlg.Free;
  end;
end;

procedure TMainForm.MenuExportCmdClick(Sender: TObject);
var
  SaveDlg: TSaveDialog;
  i: Integer;
  CmdLines: TStringList;
  RT: TRuntimeItem;
begin
  SaveDlg := TSaveDialog.Create(nil);
  try
    SaveDlg.Filter := '批处理文件 (*.bat)|*.bat|所有文件 (*.*)|*.*';
    SaveDlg.FileName := 'install_runtimes.bat';
    SaveDlg.Title := '导出安装命令';
    if SaveDlg.Execute then
    begin
      CmdLines := TStringList.Create;
      try
        CmdLines.Add('@echo off');
        CmdLines.Add('chcp 65001 >nul');
        CmdLines.Add('echo ========================================');
        CmdLines.Add('echo   FullWinRT 运行库静默安装脚本');
        CmdLines.Add('echo   生成时间: ' + DateTimeToStr(Now));
        CmdLines.Add('echo ========================================');
        CmdLines.Add('echo.');
        CmdLines.Add('echo 注意：请以管理员身份运行此脚本！');
        CmdLines.Add('echo.');
        CmdLines.Add('pause');
        CmdLines.Add('echo.');

        for i := 0 to High(FAllRuntimes) do
        begin
          RT := FAllRuntimes[i];
          CmdLines.Add('echo [' + IntToStr(i + 1) + '/' + IntToStr(Length(FAllRuntimes)) + '] 安装: ' + RT.Name);
          if RT.Category = 'DirectX' then
          begin
            CmdLines.Add('echo   [DirectX需要先解压再安装，请手动处理]');
            CmdLines.Add('REM ' + RT.FileName + ' ' + RT.SilentArgs);
          end
          else
          begin
            CmdLines.Add(RT.FileName + ' ' + RT.SilentArgs);
          end;
          CmdLines.Add('if errorlevel 1 (');
          CmdLines.Add('  echo   [警告] ' + RT.Name + ' 安装可能失败，错误码: %errorlevel%');
          CmdLines.Add(') else (');
          CmdLines.Add('  echo   [完成] ' + RT.Name + ' 安装成功');
          CmdLines.Add(')');
          CmdLines.Add('echo.');
        end;

        CmdLines.Add('echo ========================================');
        CmdLines.Add('echo   所有运行库安装完成！');
        CmdLines.Add('echo   建议重启电脑以使所有运行库生效。');
        CmdLines.Add('echo ========================================');
        CmdLines.Add('pause');

        CmdLines.SaveToFile(SaveDlg.FileName);
      finally
        CmdLines.Free;
      end;
      Log('安装命令已导出到: ' + SaveDlg.FileName);
      ShowMessage('安装命令导出成功！' + #13#10 + SaveDlg.FileName + #13#10#13#10 + '请以管理员身份运行此批处理文件。');
    end;
  finally
    SaveDlg.Free;
  end;
end;

procedure TMainForm.MenuOptionsClick(Sender: TObject);
var
  Dlg: TForm;
  chkDev: TCheckBox;
  dlgBtnOK, dlgBtnCancel: TButton;
  lblInfo: TLabel;
  OldDevMode: Boolean;
begin
  OldDevMode := FDeveloperMode;

  Dlg := TForm.Create(nil);
  try
    Dlg.Caption := '选项';
    Dlg.Width := 420;
    Dlg.Height := 200;
    Dlg.Position := poScreenCenter;
    Dlg.BorderStyle := bsDialog;
    Dlg.Color := clBtnFace;
    Dlg.Font.Color := clBlack;
    Dlg.Font.Name := 'Microsoft YaHei UI';
    Dlg.Font.Size := 10;

    lblInfo := TLabel.Create(Dlg);
    lblInfo.Parent := Dlg;
    lblInfo.Left := 20;
    lblInfo.Top := 20;
    lblInfo.Width := 360;
    lblInfo.Caption := '开发者模式将显示更多详细信息，包括下载URL、文件路径、程序输出等。';
    lblInfo.ParentFont := True;
    lblInfo.WordWrap := True;

    chkDev := TCheckBox.Create(Dlg);
    chkDev.Parent := Dlg;
    chkDev.Left := 20;
    chkDev.Top := 70;
    chkDev.Width := 360;
    chkDev.Caption := '打开开发者模式（显示路径，下载URL，程序输出）';
    chkDev.Checked := FDeveloperMode;
    chkDev.ParentFont := True;

    dlgBtnOK := TButton.Create(Dlg);
    dlgBtnOK.Parent := Dlg;
    dlgBtnOK.Left := 220;
    dlgBtnOK.Top := 120;
    dlgBtnOK.Width := 80;
    dlgBtnOK.Height := 30;
    dlgBtnOK.Caption := '确定';
    dlgBtnOK.ModalResult := mrOK;

    dlgBtnCancel := TButton.Create(Dlg);
    dlgBtnCancel.Parent := Dlg;
    dlgBtnCancel.Left := 310;
    dlgBtnCancel.Top := 120;
    dlgBtnCancel.Width := 80;
    dlgBtnCancel.Height := 30;
    dlgBtnCancel.Caption := '取消';
    dlgBtnCancel.ModalResult := mrCancel;

    if Dlg.ShowModal = mrOK then
    begin
      FDeveloperMode := chkDev.Checked;
      SaveSettings;
      UpdateDeveloperMode;
      if FDeveloperMode then
        Log('[开发者模式] 已开启')
      else
        Log('[开发者模式] 已关闭');
    end;
  finally
    Dlg.Free;
  end;
end;

procedure TMainForm.LoadSettings;
var
  Ini: TIniFile;
  IniPath: string;
begin
  IniPath := ExtractFilePath(ParamStr(0)) + 'FullWinRT.ini';
  FDeveloperMode := False;
  if FileExists(IniPath) then
  begin
    Ini := TIniFile.Create(IniPath);
    try
      FDeveloperMode := Ini.ReadBool('Settings', 'DeveloperMode', False);
    finally
      Ini.Free;
    end;
  end;
end;

procedure TMainForm.SaveSettings;
var
  Ini: TIniFile;
  IniPath: string;
begin
  IniPath := ExtractFilePath(ParamStr(0)) + 'FullWinRT.ini';
  Ini := TIniFile.Create(IniPath);
  try
    Ini.WriteBool('Settings', 'DeveloperMode', FDeveloperMode);
  finally
    Ini.Free;
  end;
end;

procedure TMainForm.UpdateDeveloperMode;
begin
  if FDeveloperMode then
  begin
    // 开发者模式：在日志里显示更多信息
    Log('[开发者模式] 临时目录: ' + FTempDir);
    Log('[开发者模式] 运行库数量: ' + IntToStr(Length(FAllRuntimes)));
  end;
end;

end.
