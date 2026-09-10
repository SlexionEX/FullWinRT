unit downloadthread;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, FileUtil, UrlMon, ActiveX, Windows;

type
  TDownloadProgressEvent = procedure(Sender: TObject; Percent: Integer;
    DownloadedKB, TotalKB: Int64) of object;

  TDownloadStatus = (dsWaiting, dsDownloading, dsCompleted, dsFailed, dsCancelled);

  { TDownloadThread }

  TDownloadThread = class(TThread)
  private
    FURL: string;
    FFileName: string;
    FPercent: Integer;
    FDownloadedKB: Int64;
    FTotalKB: Int64;
    FStatus: TDownloadStatus;
    FErrorMessage: string;
    FOnProgress: TDownloadProgressEvent;
    FCancelled: Boolean;
    procedure DoProgress;
  protected
    procedure Execute; override;
  public
    constructor Create(const URL, FileName: string);
    procedure Cancel;
    property Percent: Integer read FPercent;
    property DownloadedKB: Int64 read FDownloadedKB;
    property TotalKB: Int64 read FTotalKB;
    property Status: TDownloadStatus read FStatus;
    property ErrorMessage: string read FErrorMessage;
    property OnProgress: TDownloadProgressEvent read FOnProgress write FOnProgress;
  end;

implementation

{ TDownloadThread }

constructor TDownloadThread.Create(const URL, FileName: string);
begin
  inherited Create(True);
  FURL := URL;
  FFileName := FileName;
  FPercent := 0;
  FDownloadedKB := 0;
  FTotalKB := 0;
  FStatus := dsWaiting;
  FCancelled := False;
  FreeOnTerminate := False;
end;

procedure TDownloadThread.Cancel;
begin
  FCancelled := True;
end;

procedure TDownloadThread.DoProgress;
begin
  if Assigned(FOnProgress) then
    FOnProgress(Self, FPercent, FDownloadedKB, FTotalKB);
end;

procedure TDownloadThread.Execute;
var
  HR: HRESULT;
  Retry: Integer;
  LastError: string;
begin
  try
    FStatus := dsDownloading;

    ForceDirectories(ExtractFileDir(FFileName));

    // 显示开始下载（0%）
    FPercent := 0;
    Synchronize(@DoProgress);

    LastError := '';
    // 最多重试3次
    for Retry := 0 to 2 do
    begin
      if FCancelled then
      begin
        FStatus := dsCancelled;
        if FileExists(FFileName) then
          DeleteFileW(PWideChar(WideString(FFileName)));
        Exit;
      end;

      // 先删除已存在的文件（可能是上次失败的不完整文件）
      if FileExists(FFileName) then
        DeleteFileW(PWideChar(WideString(FFileName)));

      if Retry > 0 then
        Sleep(1000); // 重试前等待1秒

      // 用URLDownloadToFileW下载（支持HTTPS，Windows自带，简单可靠）
      HR := URLDownloadToFileW(nil, PWideChar(WideString(FURL)),
        PWideChar(WideString(FFileName)), 0, nil);

      if Succeeded(HR) and FileExists(FFileName) and (FileSize(FFileName) > 0) then
      begin
        // 下载成功
        FDownloadedKB := FileSize(FFileName) div 1024;
        FTotalKB := FDownloadedKB;
        FPercent := 100;
        Synchronize(@DoProgress);
        FStatus := dsCompleted;
        Exit;
      end
      else
      begin
        LastError := Format('下载失败 (错误码: 0x%.8x)，重试 %d/3', [HR, Retry + 1]);
        // 删除不完整的文件
        if FileExists(FFileName) then
          DeleteFileW(PWideChar(WideString(FFileName)));
      end;
    end;

    // 所有重试都失败
    raise Exception.Create(LastError);
  except
    on E: Exception do
    begin
      FStatus := dsFailed;
      FErrorMessage := E.Message;
    end;
  end;
end;

end.
