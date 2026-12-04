unit usdcard;

{
  MIT License

  KIM-1 Simulator Copyright (c) 2019, 2026 Hans Otten
  This file Copyright (c) 2026 Eduardo Casino

  Permission is hereby granted, free of charge, to any person obtaining a copy
  of this software and associated documentation files (the "Software"), to deal
  in the Software without restriction, including without limitation the rights
  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
  copies of the Software, and to permit persons to whom the Software is
  furnished to do so, subject to the following conditions:

  The above copyright notice and this permission notice shall be included in all
  copies or substantial portions of the Software.

  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
  FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
  SOFTWARE.
  }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Dialogs;

const
{$I pario.inc}

type
  TDisk = class
  private
    FGoodFlag: Boolean;
    FMountedFlag: Boolean;
    FIsOpen: Boolean;
    FReadOnlyFlag: Boolean;
    FErrorCode: Byte;
    FFilename: string;
    FFileHandle: Integer;
    procedure SetError(err: Byte);
  public
    constructor Create;
    destructor Destroy; override;
    function isGood: Boolean;
    function Mount(const FullPath, CanonicalFilename: string; ReadOnly: Boolean): Boolean;
    procedure Unmount;
    procedure CloseFHandle;
    function Read(offset: LongWord; var Buffer: array of Byte): Boolean;
    function Write(offset: LongWord; var Buffer: array of Byte): Boolean;
    function GetStatus: Byte;
    function GetError: Byte;
    function isMounted: Boolean;
    function isOpen: Boolean;
    function isReadOnly: Boolean;
    function GetFilename: string;
  end;

  TDisks = class
  private
    FDisks: array[0..MAX_DISKS-1] of TDisk;
    FErrorCode: Byte;
    FDiskImagesDir: string;
    FOnDiskChanged: TNotifyEvent;
    FFileHandle: Integer;
    FDirSearchRec: TSearchRec;
    FDirSearchActive: Boolean;
    function isDriveValid(drive: Byte): Boolean;
    procedure SetError(code: Byte);
    function FindFileInDir(const Filename: string; out FoundName: string): Boolean;
    function IsEntryExcluded(const Name: string): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    function Mount(drive: Byte; filename: string; ReadOnly: Boolean): Boolean;
    function Unmount(drive: Byte): Boolean;
    function Read(drive: Byte; offset: LongWord; var Buffer: array of Byte): Boolean;
    function Write(drive: Byte; offset: LongWord; var Buffer: array of Byte): Boolean;
    function GetStatus(drive: Byte): Byte;
    function GetErrorCode: Byte;
    function isMounted(drive: Byte): Boolean;
    function isReadOnly(drive: Byte): Boolean;
    function GetFilename(drive: Byte): string;
    function isDriveValidPublic(drive: Byte): Boolean;
    function Format(filename: string; tracks, sectors: Integer; fillPattern: Byte): Boolean;
    function Erase(filename: string): Boolean;
    function CopyFile(fromFile, destFile: string): Boolean;
    function Rename(fromFile, destFile: string): Boolean;
    function SaveConfig: Boolean;
    function LoadConfig: Boolean;
    function GetDiskImagesDir: string;
    procedure SetDiskImagesDir(const Dir: string);
    function GetFullPath(filename: string): string;
    function GetCanonicalFName(filename: string): string;

    function OpenFile(const Filename: string; ForWriting: Boolean): Boolean;
    procedure CloseFHandle;
    function ReadBytes(Count: Byte; out Buffer: TBytes; out BytesRead: Integer): Boolean;
    function WriteBytes(const Buffer: TBytes; Count: Byte): Boolean;
    function IsFileOpen: Boolean;

    procedure ResetDirListing;
    function NextDirEntry(out Name: string): Boolean;
    procedure EndDirListing;
    property OnDiskChanged: TNotifyEvent write FOnDiskChanged;
  end;

function CleanDirPath(const Dir: string): string;
function GetErrorDescription(ErrorCode: Byte): string;

implementation

{ TDisk }

constructor TDisk.Create;
begin
  inherited Create;
  FMountedFlag  := False;
  FIsOpen       := False;
  FGoodFlag     := False;
  FReadOnlyFlag := False;
  FErrorCode    := ERR_NONE;
  FFilename     := '';
  FFileHandle   := -1;
end;

destructor TDisk.Destroy;
begin
  Unmount;
  inherited;
end;

procedure TDisk.SetError(err: Byte);
begin
  FGoodFlag  := False;
  FErrorCode := err;
end;

function TDisk.isGood: Boolean;
begin
  Result := FGoodFlag;
end;

function TDisk.Mount(const FullPath, CanonicalFilename: string; ReadOnly: Boolean): Boolean;
var
  Handle: Integer;
begin
  Result     := False;
  FGoodFlag  := False;
  FErrorCode := ERR_NONE;

  try
    if ReadOnly then
      Handle := FileOpen(FullPath, fmOpenRead or fmShareDenyNone)
    else
      Handle := FileOpen(FullPath, fmOpenReadWrite or fmShareDenyNone);

    if Handle = -1 then
    begin
      SetError(ERR_FILE_NOT_FOUND);
      Exit;
    end;

    FFileHandle   := Handle;
    FReadOnlyFlag := ReadOnly;
    FFilename     := CanonicalFilename;
    FMountedFlag  := True;
    FIsOpen       := True;
    FGoodFlag     := True;
    Result        := True;
  except
    on E: Exception do
      SetError(ERR_FILE_NOT_FOUND);
      { FGoodFlag := False is already handled inside SetError }
  end;
end;

procedure TDisk.CloseFHandle;
{ Closes the file handle without changing the mounted state }
begin
  if FIsOpen and (FFileHandle <> -1) then
  begin
    FileClose(FFileHandle);
    FFileHandle := -1;
  end;
  FIsOpen := False;
end;

procedure TDisk.Unmount;
begin
  if not FMountedFlag then
    Exit;
  CloseFHandle;
  SetError(ERR_NOT_MOUNTED);
  FMountedFlag := False;
end;

function TDisk.Read(offset: LongWord; var Buffer: array of Byte): Boolean;
var
  BytesRead: Integer;
begin
  Result     := False;
  FErrorCode := ERR_NONE;

  if not FMountedFlag then
  begin
    SetError(ERR_NOT_MOUNTED);
    Exit;
  end;

  try
    FileSeek(FFileHandle, offset, soFromBeginning);
    BytesRead := FileRead(FFileHandle, Buffer, SECTOR_SIZE);

    if BytesRead <> SECTOR_SIZE then
    begin
      { NOTE: FErrorCode set directly (not via SetError) to avoid clearing
        FGoodFlag — a read error does not invalidate an otherwise healthy mount }
      FErrorCode := ERR_READ_ERROR;
      Exit;
    end;

    Result := True;
  except
    SetError(ERR_READ_ERROR);
  end;
end;

function TDisk.Write(offset: LongWord; var Buffer: array of Byte): Boolean;
var
  BytesWritten: Integer;
begin
  Result     := False;
  FErrorCode := ERR_NONE;

  if FReadOnlyFlag then
  begin
    SetError(ERR_READ_ONLY);
    Exit;
  end;

  if not FMountedFlag then
  begin
    SetError(ERR_NOT_MOUNTED);
    Exit;
  end;

  try
    FileSeek(FFileHandle, offset, soFromBeginning);
    BytesWritten := FileWrite(FFileHandle, Buffer, SECTOR_SIZE);

    if BytesWritten <> SECTOR_SIZE then
    begin
      { NOTE: same rationale as TDisk.Read — direct assignment preserves FGoodFlag }
      FErrorCode := ERR_WRITE_ERROR;
      Exit;
    end;

    Result := True;
  except
    SetError(ERR_WRITE_ERROR);
  end;
end;

function TDisk.GetStatus: Byte;
begin
  Result := 0;
  if FMountedFlag then
  begin
    Result := Result or $01;
    if FReadOnlyFlag then
      Result := Result or $02;
  end;
end;

function TDisk.GetError: Byte;
begin
  Result := FErrorCode;
end;

function TDisk.isMounted: Boolean;
begin
  Result := FMountedFlag;
end;

function TDisk.isOpen: Boolean;
begin
  Result := FIsOpen;
end;

function TDisk.isReadOnly: Boolean;
begin
  Result := FReadOnlyFlag;
end;

function TDisk.GetFilename: string;
begin
  Result := FFilename;
end;

{ TDisks }

constructor TDisks.Create;
var
  i: Integer;
begin
  inherited;
  FErrorCode       := ERR_NONE;
  FOnDiskChanged   := nil;
  FFileHandle      := -1;
  FDirSearchActive := False;
  for i := 0 to MAX_DISKS - 1 do
    FDisks[i] := TDisk.Create;
end;

destructor TDisks.Destroy;
var
  i: Integer;
begin
  CloseFHandle;
  EndDirListing;
  for i := 0 to MAX_DISKS - 1 do
    FreeAndNil(FDisks[i]);
  inherited;
end;

function TDisks.isDriveValid(drive: Byte): Boolean;
begin
  Result := drive < MAX_DISKS;
end;

procedure TDisks.SetError(code: Byte);
begin
  FErrorCode := code;
end;

function TDisks.FindFileInDir(const Filename: string; out FoundName: string): Boolean;
{ Case-insensitive search for Filename inside FDiskImagesDir.
  Returns True and sets FoundName to the canonical on-disk name when found. }
var
  SearchRec: TSearchRec;
begin
  FoundName := '';
  Result    := False;

  if FDiskImagesDir = '' then
    Exit;

  if FindFirst(FDiskImagesDir + DirectorySeparator + '*', faAnyFile, SearchRec) <> 0 then
    Exit;

  repeat
    if ((SearchRec.Attr and faDirectory) = 0) and SameText(SearchRec.Name, Filename) then
    begin
      FoundName := SearchRec.Name;
      Result    := True;
      Break;
    end;
  until FindNext(SearchRec) <> 0;

  FindClose(SearchRec);
end;

function TDisks.Mount(drive: Byte; filename: string; ReadOnly: Boolean): Boolean;
var
  i: Integer;
  FoundName, FullPath: string;
begin
  Result := False;

  if not isDriveValid(drive) then
  begin
    SetError(ERR_BAD_DRIVE);
    Exit;
  end;

  { Case-insensitive file search to get the on-disk canonical name }
  FoundName := GetCanonicalFName(filename);
  if FoundName = '' then
  begin
    SetError(ERR_FILE_NOT_FOUND);
    Exit;
  end;

  { Prevent the same image from being mounted on two drives simultaneously }
  for i := 0 to MAX_DISKS - 1 do
    if (i <> drive) and FDisks[i].isMounted and SameText(FDisks[i].GetFilename, FoundName) then
    begin
      SetError(ERR_MOUNTED);
      Exit;
    end;

  FullPath := GetFullPath(FoundName);
  FDisks[drive].Mount(FullPath, FoundName, ReadOnly);

  if not FDisks[drive].isGood then
  begin
    SetError(FDisks[drive].GetError);
    Exit;
  end;

  SetError(ERR_NONE);
  Result := True;
  if Assigned(FOnDiskChanged) then
    FOnDiskChanged(Self);
end;

function TDisks.Unmount(drive: Byte): Boolean;
begin
  Result := False;

  if not isDriveValid(drive) then
  begin
    SetError(ERR_BAD_DRIVE);
    Exit;
  end;

  FDisks[drive].Unmount;
  SetError(ERR_NONE);
  Result := True;
  if Assigned(FOnDiskChanged) then
    FOnDiskChanged(Self);
end;

function TDisks.Read(drive: Byte; offset: LongWord; var Buffer: array of Byte): Boolean;
begin
  Result := False;

  if not isDriveValid(drive) then
  begin
    SetError(ERR_BAD_DRIVE);
    Exit;
  end;

  if not FDisks[drive].isMounted then
  begin
    SetError(ERR_NOT_MOUNTED);
    Exit;
  end;

  if FDisks[drive].Read(offset, Buffer) then
    SetError(ERR_NONE)
  else
    SetError(FDisks[drive].GetError);

  Result := FErrorCode = ERR_NONE;
end;

function TDisks.Write(drive: Byte; offset: LongWord; var Buffer: array of Byte): Boolean;
begin
  Result := False;

  if not isDriveValid(drive) then
  begin
    SetError(ERR_BAD_DRIVE);
    Exit;
  end;

  if not FDisks[drive].isMounted then
  begin
    SetError(ERR_NOT_MOUNTED);
    Exit;
  end;

  if FDisks[drive].Write(offset, Buffer) then
    SetError(ERR_NONE)
  else
    SetError(FDisks[drive].GetError);

  Result := FErrorCode = ERR_NONE;
end;

function TDisks.GetStatus(drive: Byte): Byte;
begin
  if isDriveValid(drive) then
    Result := FDisks[drive].GetStatus
  else
    Result := $80;
end;

function TDisks.GetErrorCode: Byte;
begin
  Result := FErrorCode;
end;

function TDisks.isMounted(drive: Byte): Boolean;
begin
  Result := isDriveValid(drive) and FDisks[drive].isMounted;
end;

function TDisks.isReadOnly(drive: Byte): Boolean;
begin
  Result := isDriveValid(drive) and FDisks[drive].isReadOnly;
end;

function TDisks.GetFilename(drive: Byte): string;
begin
  Result := '';
  if isDriveValid(drive) then
    Result := FDisks[drive].GetFilename;
end;

function TDisks.isDriveValidPublic(drive: Byte): Boolean;
begin
  Result := isDriveValid(drive);
end;

function TDisks.Format(filename: string; tracks, sectors: Integer; fillPattern: Byte): Boolean;
var
  Handle: Integer;
  Buffer: array[0..SECTOR_SIZE-1] of Byte;
  i, totalSectors, BytesWritten: Integer;
  FullPath, FoundName: string;
begin
  Result := False;
  SetError(ERR_NONE);

  if FindFileInDir(filename, FoundName) then
  begin
    SetError(ERR_FILE_EXISTS);
    Exit;
  end;

  FullPath := FDiskImagesDir + DirectorySeparator + filename;

  try
    Handle := FileCreate(FullPath);
    if Handle = -1 then
    begin
      SetError(ERR_WRITE_ERROR);
      Exit;
    end;

    for i := 0 to SECTOR_SIZE - 1 do
      Buffer[i] := fillPattern;

    totalSectors := tracks * sectors;
    for i := 0 to totalSectors - 1 do
    begin
      BytesWritten := FileWrite(Handle, Buffer, SECTOR_SIZE);
      if BytesWritten <> SECTOR_SIZE then
      begin
        FileClose(Handle);
        DeleteFile(FullPath);
        SetError(ERR_WRITE_ERROR);
        Exit;
      end;
    end;

    FileClose(Handle);
    Result := True;
  except
    SetError(ERR_WRITE_ERROR);
  end;
end;

function TDisks.Erase(filename: string): Boolean;
var
  FullPath, FoundName: string;
begin
  Result := False;
  SetError(ERR_NONE);

  if not FindFileInDir(filename, FoundName) then
  begin
    SetError(ERR_FILE_NOT_FOUND);
    Exit;
  end;

  FullPath := FDiskImagesDir + DirectorySeparator + FoundName;

  try
    if not DeleteFile(FullPath) then
    begin
      SetError(ERR_WRITE_ERROR);
      Exit;
    end;
    Result := True;
  except
    SetError(ERR_WRITE_ERROR);
  end;
end;

function TDisks.CopyFile(fromFile, destFile: string): Boolean;
{ Copies fromFile to destFile inside FDiskImagesDir.
  Fails if the source does not exist or the destination already exists. }
var
  SourceHandle, DestHandle: Integer;
  Buffer: array[0..SECTOR_SIZE-1] of Byte;
  BytesRead: Integer;
  FullSourcePath, FullDestPath: string;
  FoundSourceName, FoundDestName: string;
  SearchRec: TSearchRec;
begin
  Result := False;
  SetError(ERR_NONE);

  { Scan directory once to resolve both names in a single pass }
  FoundSourceName := '';
  FoundDestName   := '';
  if (FDiskImagesDir <> '') and
     (FindFirst(FDiskImagesDir + DirectorySeparator + '*', faAnyFile, SearchRec) = 0) then
  begin
    repeat
      if (SearchRec.Attr and faDirectory) = 0 then
      begin
        if (FoundSourceName = '') and SameText(SearchRec.Name, fromFile) then
          FoundSourceName := SearchRec.Name;
        if (FoundDestName = '') and SameText(SearchRec.Name, destFile) then
          FoundDestName := SearchRec.Name;
      end;
    until FindNext(SearchRec) <> 0;
    FindClose(SearchRec);
  end;

  if FoundSourceName = '' then
  begin
    SetError(ERR_FILE_NOT_FOUND);
    Exit;
  end;

  if FoundDestName <> '' then
  begin
    SetError(ERR_FILE_EXISTS);
    Exit;
  end;

  FullSourcePath := FDiskImagesDir + DirectorySeparator + FoundSourceName;
  FullDestPath   := FDiskImagesDir + DirectorySeparator + destFile;

  try
    SourceHandle := FileOpen(FullSourcePath, fmOpenRead or fmShareDenyNone);
    if SourceHandle = -1 then
    begin
      SetError(ERR_FILE_NOT_FOUND);
      Exit;
    end;

    DestHandle := FileCreate(FullDestPath);
    if DestHandle = -1 then
    begin
      FileClose(SourceHandle);
      SetError(ERR_WRITE_ERROR);
      Exit;
    end;

    repeat
      BytesRead := FileRead(SourceHandle, Buffer, SECTOR_SIZE);
      if (BytesRead > 0) and (FileWrite(DestHandle, Buffer, BytesRead) <> BytesRead) then
      begin
        FileClose(SourceHandle);
        FileClose(DestHandle);
        DeleteFile(FullDestPath);
        SetError(ERR_WRITE_ERROR);
        Exit;
      end;
    until BytesRead = 0;

    FileClose(SourceHandle);
    FileClose(DestHandle);
    Result := True;
  except
    SetError(ERR_WRITE_ERROR);
  end;
end;

function TDisks.Rename(fromFile, destFile: string): Boolean;
{ Resolves the canonical on-disk source name, verifies the destination does
  not already exist, then delegates to the OS rename syscall via RenameFile. }
var
  FoundSourceName, FoundDestName: string;
  FullSourcePath, FullDestPath: string;
  SearchRec: TSearchRec;
begin
  Result := False;
  SetError(ERR_NONE);

  { Resolve both names in a single directory pass }
  FoundSourceName := '';
  FoundDestName   := '';
  if (FDiskImagesDir <> '') and
     (FindFirst(FDiskImagesDir + DirectorySeparator + '*', faAnyFile, SearchRec) = 0) then
  begin
    repeat
      if (SearchRec.Attr and faDirectory) = 0 then
      begin
        if (FoundSourceName = '') and SameText(SearchRec.Name, fromFile) then
          FoundSourceName := SearchRec.Name;
        if (FoundDestName = '') and SameText(SearchRec.Name, destFile) then
          FoundDestName := SearchRec.Name;
      end;
    until FindNext(SearchRec) <> 0;
    FindClose(SearchRec);
  end;

  if FoundSourceName = '' then
  begin
    SetError(ERR_FILE_NOT_FOUND);
    Exit;
  end;

  if FoundDestName <> '' then
  begin
    SetError(ERR_FILE_EXISTS);
    Exit;
  end;

  FullSourcePath := FDiskImagesDir + DirectorySeparator + FoundSourceName;
  FullDestPath   := FDiskImagesDir + DirectorySeparator + destFile;

  if not RenameFile(FullSourcePath, FullDestPath) then
  begin
    SetError(ERR_WRITE_ERROR);
    Exit;
  end;

  Result := True;
end;

function TDisks.SaveConfig: Boolean;
var
  FConfigFileName: string;
  ConfigFile: TextFile;
  i: Integer;
begin
  Result := False;
  SetError(ERR_NONE);

  FConfigFileName := FDiskImagesDir + DirectorySeparator + 'SD.cfg';

  try
    { ForceDirectories succeeds when the directory already exists }
    if not ForceDirectories(FDiskImagesDir) then
    begin
      SetError(ERR_WRITE_ERROR);
      Exit;
    end;

    AssignFile(ConfigFile, FConfigFileName);
    Rewrite(ConfigFile);

    WriteLn(ConfigFile, '# SD Card Disk Configuration');
    WriteLn(ConfigFile, '# Format: drive:filename or driveR:filename (for read-only)');

    for i := 0 to MAX_DISKS - 1 do
      if FDisks[i].isMounted then
      begin
        if FDisks[i].isReadOnly then
          WriteLn(ConfigFile, IntToStr(i) + 'R:' + FDisks[i].GetFilename)
        else
          WriteLn(ConfigFile, IntToStr(i) + ':' + FDisks[i].GetFilename);
      end;

    CloseFile(ConfigFile);
    Result := True;
  except
    SetError(ERR_WRITE_ERROR);
  end;
end;

function TDisks.LoadConfig: Boolean;
{ Config line format: drive:filename  or  driveR:filename (for read-only)
  Lines starting with '#' and blank lines are ignored. }
var
  FConfigFileName: string;
  ConfigFile: TextFile;
  Line, FileName: string;
  Drive: Integer;
  ReadOnly: Boolean;
  FilenameStart: Integer;
begin
  Result := True;
  SetError(ERR_NONE);

  FConfigFileName := FDiskImagesDir + DirectorySeparator + 'SD.cfg';

  if not FileExists(FConfigFileName) then
    Exit(True);

  try
    AssignFile(ConfigFile, FConfigFileName);
    Reset(ConfigFile);

    while not Eof(ConfigFile) do
    begin
      ReadLn(ConfigFile, Line);
      Line := Trim(Line);

      if (Line = '') or (Line[1] = '#') then
        Continue;

      if Length(Line) < 2 then
        Continue;

      { First character is the drive digit }
      if not (Line[1] in ['0'..'3']) then
        Continue;
      Drive := Ord(Line[1]) - Ord('0');

      { Optional 'R' after the drive digit signals read-only }
      if (Length(Line) >= 2) and (UpCase(Line[2]) = 'R') then
      begin
        ReadOnly      := True;
        FilenameStart := 4; { skip 'nR:' }
      end
      else
      begin
        ReadOnly      := False;
        FilenameStart := 3; { skip 'n:' }
      end;

      FileName := Trim(Copy(Line, FilenameStart, MaxInt));
      if FileName <> '' then
        if not Mount(Drive, FileName, ReadOnly) then
          MessageDlg('Error',
            'Failed to mount disk ' + IntToStr(Drive) + ': "' + FileName + '": ' +
            GetErrorDescription(GetErrorCode),
            mtError, [mbOK], 0);
    end;

    CloseFile(ConfigFile);
  except
    SetError(ERR_FILE_NOT_FOUND);
    Result := False;
  end;
end;

procedure TDisks.SetDiskImagesDir(const Dir: string);
begin
  FDiskImagesDir := CleanDirPath(Dir);
end;

function TDisks.GetDiskImagesDir: string;
begin
  Result := FDiskImagesDir;
end;

function TDisks.GetFullPath(filename: string): string;
begin
  Result := FDiskImagesDir + DirectorySeparator + filename;
end;

function TDisks.GetCanonicalFName(filename: string): string;
{ Returns the canonical on-disk name for filename (case-insensitive match),
  or an empty string if the file is not found. }
var
  FoundName: string;
begin
  if FindFileInDir(filename, FoundName) then
    Result := FoundName
  else
    Result := '';
end;

function TDisks.IsEntryExcluded(const Name: string): Boolean;
begin
  Result := (Name[1] = '.')
         or (Name[1] = '_');
end;


function TDisks.OpenFile(const Filename: string; ForWriting: Boolean): Boolean;
var
  Handle: Integer;
  CanonicalFName, FullPath: string;
begin
  Result := False;
  CloseFHandle;

  if ForWriting then
    FullPath := GetFullPath(Filename)
  else
  begin
    CanonicalFName := GetCanonicalFName(Filename);
    if CanonicalFName = '' then
      Exit;
    FullPath := GetFullPath(CanonicalFName);
  end;

  try
    if ForWriting then
      Handle := FileCreate(FullPath)
    else
      Handle := FileOpen(FullPath, fmOpenRead or fmShareDenyNone);

    if Handle = -1 then
      Exit;

    FFileHandle := Handle;
    Result      := True;
  except
    on E: Exception do
      ;
  end;
end;

procedure TDisks.CloseFHandle;
begin
  if FFileHandle <> -1 then
  begin
    FileClose(FFileHandle);
    FFileHandle := -1;
  end;
end;

function TDisks.ReadBytes(Count: Byte; out Buffer: TBytes; out BytesRead: Integer): Boolean;
begin
  Result    := False;
  BytesRead := 0;
  Buffer    := nil;

  if FFileHandle = -1 then
    Exit;

  try
    SetLength(Buffer, Count);
    if Count > 0 then
      BytesRead := FileRead(FFileHandle, Buffer[0], Count);
    Result := True;
  except
    ;
  end;
end;

function TDisks.WriteBytes(const Buffer: TBytes; Count: Byte): Boolean;
var
  BytesWritten: Integer;
begin
  Result := False;

  if FFileHandle = -1 then
    Exit;

  if Count = 0 then
  begin
    Result := True;
    Exit;
  end;

  try
    BytesWritten := FileWrite(FFileHandle, Buffer[0], Count);
    Result       := BytesWritten = Count;
  except
    ;
  end;
end;

function TDisks.IsFileOpen: Boolean;
begin
  Result := FFileHandle <> -1;
end;


procedure TDisks.ResetDirListing;
begin
  EndDirListing;
end;

function TDisks.NextDirEntry(out Name: string): Boolean;
var
  PathPattern: string;
begin
  Result := False;
  Name   := '';

  if FDiskImagesDir = '' then
    Exit;

  if not FDirSearchActive then
  begin
    PathPattern      := FDiskImagesDir + DirectorySeparator + '*';
    FDirSearchActive := FindFirst(PathPattern, faAnyFile, FDirSearchRec) = 0;
    if not FDirSearchActive then
      Exit;
  end
  else
  begin
    if FindNext(FDirSearchRec) <> 0 then
    begin
      FindClose(FDirSearchRec);
      FDirSearchActive := False;
      Exit;
    end;
  end;

  { Skip subdirectories and excluded filenames }
  while ((FDirSearchRec.Attr and faDirectory) <> 0) or IsEntryExcluded(FDirSearchRec.Name) do
  begin
    if FindNext(FDirSearchRec) <> 0 then
    begin
      FindClose(FDirSearchRec);
      FDirSearchActive := False;
      Exit;
    end;
  end;

  Name   := FDirSearchRec.Name;
  Result := True;
end;

procedure TDisks.EndDirListing;
begin
  if FDirSearchActive then
  begin
    FindClose(FDirSearchRec);
    FDirSearchActive := False;
  end;
end;


function CleanDirPath(const Dir: string): string;
{ Strips a trailing directory separator, if present }
begin
  if (Dir <> '') and (Dir[Length(Dir)] = DirectorySeparator) then
    Result := Copy(Dir, 1, Length(Dir) - 1)
  else
    Result := Dir;
end;

function GetErrorDescription(ErrorCode: Byte): string;
begin
  case ErrorCode of
    ERR_NONE:               Result := 'No error';
    ERR_FEATURE_DISABLED:   Result := 'Feature disabled';
    ERR_FILE_EXISTS:        Result := 'File already exists';
    ERR_NOT_MOUNTED:        Result := 'No disk mounted';
    ERR_MOUNTED:            Result := 'Disk already mounted';
    ERR_FILE_NOT_FOUND:     Result := 'File not found';
    ERR_READ_ONLY:          Result := 'Disk is read-only';
    ERR_BAD_DRIVE:          Result := 'Invalid drive number';
    ERR_BAD_TRACK:          Result := 'Invalid track';
    ERR_BAD_SECTOR:         Result := 'Invalid sector';
    ERR_READ_ERROR:         Result := 'Read error';
    ERR_WRITE_ERROR:        Result := 'Write error';
    ERR_DEVICE_NOT_PRESENT: Result := 'Device not present';
    ERR_NOT_IMPLEMENTED:    Result := 'Not implemented';
  else
    Result := 'Unknown error (' + IntToStr(ErrorCode) + ')';
  end;
end;

end.

