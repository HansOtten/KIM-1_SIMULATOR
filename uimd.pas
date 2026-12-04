{
  MIT License

  KIM-1 Simulator Copyright (c) 2019, 2026 Hans Otten
  This file Copyright (c) 2026 Eduardo Casino

  IMD disk image format support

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

unit uimd;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Dialogs;

{$I uimd.inc}
{$I upd765.inc}

const
  CONFIG_FILE = 'mounts.cfg';

type
  EImdError = class(Exception);
  TImageOperation = (ioRename, ioCopy);

  TImdController = class
  private
    FImd                  : TImdDiskInfo;
    FDiskImagesDir        : string;
    FErrorCode            : Byte;
    FOnDiskChanged        : TNotifyEvent;
    FCurrentMaxDMATransfer: Word;
    FBytesTransferred     : Word;

    { Low-level helpers }
    function  GetSectorSize(SizeCode: Byte): Integer;
    function  GetPhysicalSector(Track: PImdTrack; Sect: Integer): Integer;
    function  IsCompatibleMedia(Track: PImdTrack; IsMFM: Boolean): Boolean;
    procedure InvalidateTrack(Track: PImdTrack);

    { File-level helpers }
    function  CheckFileHeader(Handle: THandle): Boolean;
    function  ParseDiskImg(Disk: PImdDisk): Boolean;
    function  SeekTrackInternal(Disk: PImdDisk; Head, Cyl: Byte): Byte;

    { Sector expansion: convert a compressed sector to normal in the image file }
    function  UncompressSector(Disk: PImdDisk; Sector: Integer): Boolean;

    { Recalculate in-memory maps after a sector expansion }
    procedure RecalculateTrackInfo(Track: PImdTrack; Sector: Integer);
    procedure RecalculateTrackMap(Disk: PImdDisk; Head, Cyl: Byte; SizeInc: Integer);

    { Determine how many data bytes to transfer; returns 0 and sets result on error }
    function  GetNBytesToTransmit(Disk: PImdDisk; NBytes, DTL: Byte;
                                  var Status: array of Byte): Integer;

    { Returns True when the sector should be silently skipped (SK=True),
      or False after setting ST2_CM when SK=False and there is a mode mismatch }
    function  SkipSector(SK: Boolean; Mode: TDataMode; SType: Byte;
                         var Status: array of Byte): Boolean;

    { Common cylinder/head validity checks for read/write commands }
    function  DataCmdChecks(Disk: PImdDisk; Head, Cyl: Byte; MFM: Boolean;
                            var Status: array of Byte): Boolean;

    { Path / name helpers }
    function  CheckFileNameInDir(const FileName: string;
                                 out FoundName: string): Boolean;
    function  IsEntryExcluded(const Name: string): Boolean;
    function  GetFullPath(const FileName: string): string;

    { Drive helpers }
    function  IsDriveValid(Drive: Byte): Boolean;
    function  IsImageMounted(const FileName: string): Boolean;

    function  ImageCopyOrRename(const Source, Dest: string;
                                Operation: TImageOperation; Overwrite: Boolean;
                                out Status: array of Byte): Boolean;
  public
    constructor Create;
    destructor  Destroy; override;

    procedure SetDiskImagesDir(const Dir: string);
    function  GetDiskImagesDir: string;

    function  Mount(Drive: Byte; const FileName: string;
                    ReadOnly: Boolean;
                    out Status: array of Byte): Boolean;
    function  Unmount(Drive: Byte): Boolean;
    function  IsMounted(Drive: Byte): Boolean;
    function  IsReadOnly(Drive: Byte): Boolean;
    function  GetImageName(Drive: Byte): string;
    function  GetStatus(Drive: Byte): Byte;
    procedure SetDriveStatusBit(Drive: Byte; Status: Byte);
    function  GetErrorCode: Byte;
    function  GetErrorDescription: string;

    { Seek the drive head to (Head, Cyl); returns Cyl on success, $FF on error }
    function  SeekTrack(Drive: Byte; Head, Cyl: Byte): Byte;

    procedure ReadID(Drive: Byte; MFM: Boolean;
                     out Status: array of Byte);
    procedure ReadData(Drive: Byte; Buffer: TBytes; Offset: Integer;
                       MT, MFM, SK: Boolean;
                       Head, Cyl, Sect, NBytes, EOT, DTL: Byte;
                       Mode: TDataMode;
                       out Status: array of Byte;
                       MaxDMASize: Word; DoCopy: Boolean; DMAMem: Pointer);
    procedure WriteData(Drive: Byte; Buffer: TBytes; Offset: Integer;
                        MT, MFM, SK: Boolean;
                        Head, Cyl, Sect, NBytes, EOT, DTL: Byte;
                        Mode: TDataMode;
                        out Status: array of Byte;
                        MaxDMASize: Word; DoCopy: Boolean; DMAMem: Pointer);
    { Buffer[0..NSect*4-1] contains NSect TFormatBuf entries from the host }
    procedure FormatTrack(Drive: Byte; Buffer: TBytes; MFM: Boolean;
                          Head, NSect, NBytes, Filler: Byte;
                          out Status: array of Byte;
                          MaxDMASize: Word; DoCopy: Boolean; DMAMem: Pointer);

    function  NewImage(const FileName: string;
                       Heads, Tracks, Sectors, BPS: Byte;
                       Filler: Byte; Compressed: Boolean;
                       out Status: array of Byte): Boolean;
    function  ImageCopy(const Source, Dest: string;
                        Overwrite: Boolean;
                        out Status: array of Byte): Boolean;
    function  ImageRename(const Source, Dest: string;
                          out Status: array of Byte): Boolean;
    function  ImageErase(const FileName: string;
                         out Status: array of Byte): Boolean;

    procedure InitDirListing;
    function  NextDirEntry(out FileName: string): Boolean;
    procedure EndDirListing;

    function  SaveConfig: Boolean;
    function  LoadConfig: Boolean;

    property OnDiskChanged: TNotifyEvent write FOnDiskChanged;
  end;

function CleanDirPath(const Dir: string): string;

implementation

function CleanDirPath(const Dir: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(Dir);
end;

function TImdController.GetSectorSize(SizeCode: Byte): Integer;
begin
  if SizeCode < NUM_SECTOR_SIZES then
    Result := SECTOR_SIZES[SizeCode]
  else
    Result := 0;
end;

function TImdController.GetPhysicalSector(Track: PImdTrack;
  Sect: Integer): Integer;
var
  NSect: Integer;
begin
  Result := -1;
  for NSect := 0 to Track^.Data.Sectors - 1 do
    if Sect = Track^.SectorMap[NSect] then
    begin
      Result := NSect;
      Exit;
    end;
end;

function TImdController.IsCompatibleMedia(Track: PImdTrack;
  IsMFM: Boolean): Boolean;
begin
  { Only modes 0 (FM 250/300 kbps) and 3 (MFM 500 kbps) are supported,
    size code must be <= 3 (up to 1024 B), and the mode must match MF bit. }
  Result :=
    ((Track^.Data.Mode = 0) or (Track^.Data.Mode = 3)) and
    (Track^.Data.Size <= 3) and
    not ((Track^.Data.Mode = 0) and IsMFM) and
    not ((Track^.Data.Mode = 3) and not IsMFM);
end;

procedure TImdController.InvalidateTrack(Track: PImdTrack);
begin
  { $FF is never a valid head number, so SeekTrackInternal will always re-seek }
  Track^.Data.Head := $FF;
end;

function TImdController.CheckFileHeader(Handle: THandle): Boolean;
var
  Signature : LongWord;
  C         : Byte;
  BytesRead : Integer;
begin
  Result := False;

  if FileSeek(Handle, 0, soFromBeginning) <> 0 then Exit;

  BytesRead := FileRead(Handle, Signature, SizeOf(Signature));
  if BytesRead <> SizeOf(Signature) then Exit;

  { Scan for the 0x1A end-of-header marker }
  C := 0;
  repeat
    BytesRead := FileRead(Handle, C, 1);
  until (BytesRead <> 1) or (C = $1A);

  Result := (C = $1A) and (Signature = IMD_SIGNATURE);
end;

function TImdController.ParseDiskImg(Disk: PImdDisk): Boolean;
var
  Track       : Integer;
  BytesRead   : Integer;
  LastMode    : Byte;
  MaxHead     : Byte;
  MaxCyl      : Byte;
  TrackStart  : Int64;
  SectCylMap  : Boolean;
  SectHeadMap : Boolean;
  HeadNo      : Byte;
  NSect       : Integer;
  SType       : Byte;
  CurPos      : Int64;
begin
  Result := False;

  if Disk^.FileHandle = THandle(-1) then Exit;
  if not CheckFileHeader(Disk^.FileHandle) then Exit;

  LastMode := 0;
  MaxHead  := 0;
  MaxCyl   := 0;

  for Track := 0 to MAX_HEADS * MAX_CYLINDERS - 1 do
  begin
    TrackStart := FileSeek(Disk^.FileHandle, 0, soFromCurrent);
    if TrackStart < 0 then Exit;

    BytesRead := FileRead(Disk^.FileHandle,
                          Disk^.CurrentTrack.Imd.Data, SizeOf(TImdData));
    if BytesRead = 0 then Break;   { clean EOF – no more tracks }
    if BytesRead <> SizeOf(TImdData) then Exit;  { truncated }

    SectCylMap  := (Disk^.CurrentTrack.Imd.Data.Head and $80) <> 0;
    SectHeadMap := (Disk^.CurrentTrack.Imd.Data.Head and $40) <> 0;
    HeadNo      :=  Disk^.CurrentTrack.Imd.Data.Head and $3F;

    if (Track <> 0) and
       (Disk^.CurrentTrack.Imd.Data.Mode <> LastMode) then
      Exit;  { mixed modes – not supported }

    LastMode := Disk^.CurrentTrack.Imd.Data.Mode;

    if HeadNo > MaxHead then MaxHead := HeadNo;
    if Disk^.CurrentTrack.Imd.Data.Cylinder > MaxCyl then
      MaxCyl := Disk^.CurrentTrack.Imd.Data.Cylinder;

    Disk^.TrackMap[HeadNo][Disk^.CurrentTrack.Imd.Data.Cylinder] :=
      LongWord(TrackStart);

    { Skip sector-number map + optional cylinder/head maps }
    CurPos := TrackStart + SizeOf(TImdData) +
              Disk^.CurrentTrack.Imd.Data.Sectors *
              Int64(1 + Ord(SectCylMap) + Ord(SectHeadMap));

    if FileSeek(Disk^.FileHandle, CurPos, soFromBeginning) < 0 then Exit;

    { Scan sector data to advance to the next track }
    for NSect := 0 to Disk^.CurrentTrack.Imd.Data.Sectors - 1 do
    begin
      BytesRead := FileRead(Disk^.FileHandle, SType, 1);
      if BytesRead <> 1 then Exit;

      if SType = IMD_UNAVAILABLE then
        Exit;  { corrupt image }

      CurPos := FileSeek(Disk^.FileHandle, 0, soFromCurrent);
      if CurPos < 0 then Exit;

      if (SType and IMD_TYPE_NORMAL_MASK) <> 0 then
        { Normal sector: advance past all data bytes }
        CurPos := CurPos + GetSectorSize(Disk^.CurrentTrack.Imd.Data.Size)
      else
        { Compressed sector: only one fill byte follows the type byte }
        Inc(CurPos);

      if FileSeek(Disk^.FileHandle, CurPos, soFromBeginning) < 0 then Exit;
    end;
  end;

  Disk^.Cylinders := MaxCyl  + 1;
  Disk^.Heads     := MaxHead + 1;
  Result := True;
end;

function TImdController.SeekTrackInternal(Disk: PImdDisk;
  Head, Cyl: Byte): Byte;
var
  BytesRead   : Integer;
  SectCylMap  : Boolean;
  SectHeadMap : Boolean;
  Idx         : Int64;
  NSect       : Integer;
begin
  Result := $FF;

  if (Head >= Disk^.Heads) or
     (Cyl  >= Disk^.Cylinders) or
     (Disk^.FileHandle = THandle(-1)) then
    Exit;

  { Already positioned on this track? }
  if (Head = Disk^.CurrentTrack.Imd.Data.Head) and
     (Cyl  = Disk^.CurrentTrack.Imd.Data.Cylinder) then
  begin
    Result := Cyl;
    Exit;
  end;

  Idx := Disk^.TrackMap[Head][Cyl];
  if FileSeek(Disk^.FileHandle, Idx, soFromBeginning) < 0 then Exit;

  Disk^.CurrentTrack.TrackIndex := LongWord(Idx);

  { Read track header }
  BytesRead := FileRead(Disk^.FileHandle,
                        Disk^.CurrentTrack.Imd.Data, SizeOf(TImdData));
  if BytesRead <> SizeOf(TImdData) then Exit;

  SectCylMap  := (Disk^.CurrentTrack.Imd.Data.Head and $80) <> 0;
  SectHeadMap := (Disk^.CurrentTrack.Imd.Data.Head and $40) <> 0;
  Disk^.CurrentTrack.Imd.Data.Head :=
    Disk^.CurrentTrack.Imd.Data.Head and $3F;

  { Read sector-number map }
  BytesRead := FileRead(Disk^.FileHandle,
                        Disk^.CurrentTrack.Imd.SectorMap[0],
                        Disk^.CurrentTrack.Imd.Data.Sectors);
  if BytesRead <> Disk^.CurrentTrack.Imd.Data.Sectors then Exit;

  { Skip optional cylinder/head maps to reach sector data }
  Idx := FileSeek(Disk^.FileHandle, 0, soFromCurrent);
  if Idx < 0 then Exit;
  Idx := Idx + Disk^.CurrentTrack.Imd.Data.Sectors *
               Int64(Ord(SectCylMap) + Ord(SectHeadMap));

  Disk^.CurrentTrack.DataIndex := LongWord(Idx);

  if FileSeek(Disk^.FileHandle, Idx, soFromBeginning) < 0 then Exit;

  { Build per-sector index table }
  for NSect := 0 to Disk^.CurrentTrack.Imd.Data.Sectors - 1 do
  begin
    Disk^.CurrentTrack.Imd.SectorInfo[NSect].Index := LongWord(Idx);

    BytesRead := FileRead(Disk^.FileHandle,
                          Disk^.CurrentTrack.Imd.SectorInfo[NSect].SType, 1);
    if BytesRead <> 1 then Exit;

    Idx := FileSeek(Disk^.FileHandle, 0, soFromCurrent);
    if Idx < 0 then Exit;

    if (Disk^.CurrentTrack.Imd.SectorInfo[NSect].SType
        and IMD_TYPE_NORMAL_MASK) <> 0 then
      Idx := Idx + GetSectorSize(Disk^.CurrentTrack.Imd.Data.Size)
    else
      Inc(Idx);

    if FileSeek(Disk^.FileHandle, Idx, soFromBeginning) < 0 then Exit;
  end;

  Result := Cyl;
end;

function TImdController.UncompressSector(Disk: PImdDisk;
  Sector: Integer): Boolean;
{
  Expands a compressed sector (2 bytes in the file) to its full size in-place.
  All data after the compressed sector is shifted forward by (SectorSize - 1)
  bytes, and the sector payload is filled with the compressed fill byte.
  The in-memory TrackMap and SectorInfo are updated accordingly.
}
var
  Idx        : Int64;
  InitPos    : Int64;
  SectorSize : Int64;
  FileSize   : Int64;
  TailSize   : Int64;
  TailBuf    : TBytes;
  FillByte   : Byte;
  NewType    : Byte;
  i          : Integer;
begin
  Result := False;

  Idx        := Disk^.CurrentTrack.Imd.SectorInfo[Sector].Index;
  InitPos    := Idx + 2;   { position right after type byte + fill byte }
  SectorSize := GetSectorSize(Disk^.CurrentTrack.Imd.Data.Size);

  { Get current file size }
  FileSize := FileSeek(Disk^.FileHandle, 0, soFromEnd);
  if FileSize < 0 then Exit;

  TailSize := FileSize - InitPos;
  if TailSize < 0 then TailSize := 0;

  { Read everything from InitPos to EOF }
  SetLength(TailBuf, TailSize);
  if TailSize > 0 then
  begin
    if FileSeek(Disk^.FileHandle, InitPos, soFromBeginning) < 0 then Exit;
    if FileRead(Disk^.FileHandle, TailBuf[0], TailSize) <> TailSize then Exit;
  end;

  { Write it back shifted (SectorSize - 1) bytes forward }
  if FileSeek(Disk^.FileHandle,
              InitPos + SectorSize - 1, soFromBeginning) < 0 then Exit;
  if TailSize > 0 then
    if FileWrite(Disk^.FileHandle, TailBuf[0], TailSize) <> TailSize then Exit;

  { Read the fill byte from the original compressed-sector payload }
  if FileSeek(Disk^.FileHandle, Idx + 1, soFromBeginning) < 0 then Exit;
  if FileRead(Disk^.FileHandle, FillByte, 1) <> 1 then Exit;

  { Build the expanded sector: [NormalType, fill, fill, ..., fill] }
  NewType := Disk^.CurrentTrack.Imd.SectorInfo[Sector].SType - 1;
  SetLength(TailBuf, SectorSize + 1);
  TailBuf[0] := NewType;
  for i := 1 to SectorSize do
    TailBuf[i] := FillByte;

  if FileSeek(Disk^.FileHandle, Idx, soFromBeginning) < 0 then Exit;
  if FileWrite(Disk^.FileHandle, TailBuf[0], SectorSize + 1) <> SectorSize + 1 then Exit;

  { Update in-memory maps }
  RecalculateTrackMap(Disk,
    Disk^.CurrentTrack.Imd.Data.Head,
    Disk^.CurrentTrack.Imd.Data.Cylinder,
    SectorSize - 1);
  RecalculateTrackInfo(@Disk^.CurrentTrack.Imd, Sector);

  { Update the sector type in the in-memory track descriptor }
  Disk^.CurrentTrack.Imd.SectorInfo[Sector].SType := NewType;

  Result := True;
end;

procedure TImdController.RecalculateTrackInfo(Track: PImdTrack;
  Sector: Integer);
var
  SizeInc : Integer;
  S       : Integer;
begin
  SizeInc := GetSectorSize(Track^.Data.Size) - 1;
  for S := Sector + 1 to Track^.Data.Sectors - 1 do
    Track^.SectorInfo[S].Index :=
      Track^.SectorInfo[S].Index + LongWord(SizeInc);
end;

procedure TImdController.RecalculateTrackMap(Disk: PImdDisk;
  Head, Cyl: Byte; SizeInc: Integer);
var
  H : Byte;
  C : Byte;
begin
  { Update remaining heads on the same cylinder }
  for H := Head + 1 to Disk^.Heads - 1 do
    Disk^.TrackMap[H][Cyl] :=
      Disk^.TrackMap[H][Cyl] + LongWord(SizeInc);

  { Update all heads on subsequent cylinders }
  for C := Cyl + 1 to Disk^.Cylinders - 1 do
    for H := 0 to Disk^.Heads - 1 do
      Disk^.TrackMap[H][C] :=
        Disk^.TrackMap[H][C] + LongWord(SizeInc);
end;

function TImdController.GetNBytesToTransmit(Disk: PImdDisk;
  NBytes, DTL: Byte; var Status: array of Byte): Integer;
var
  SectorSize : Integer;
begin
  Result     := 0;
  SectorSize := GetSectorSize(Disk^.CurrentTrack.Imd.Data.Size);

  if Disk^.CurrentTrack.Imd.Data.Size <> NBytes then
  begin
    if NBytes = $00 then
    begin
      { DTL limits the transfer, but never beyond the actual sector size }
      if DTL > SectorSize then Result := SectorSize
      else                      Result := DTL;
    end
    else
    begin
      { Size mismatch and not DTL-mode → Data Error }
      if Length(Status) > 0 then
        Status[0] := Status[0] or ST0_ABNORMAL_TERM;
      if Length(Status) > 1 then Status[1] := ST1_DE;
      if Length(Status) > 6 then
        Status[6] := Disk^.CurrentTrack.Imd.Data.Size;
      { Result stays 0 – caller must exit immediately }
    end;
  end
  else
    Result := GetSectorSize(NBytes);
end;

function TImdController.SkipSector(SK: Boolean; Mode: TDataMode;
  SType: Byte; var Status: array of Byte): Boolean;
var
  IsDeleted : Boolean;
begin
  Result    := False;
  IsDeleted := (SType = IMD_NORMAL_DEL)     or
               (SType = IMD_NORMAL_DEL_ERR) or
               (SType = IMD_COMPRESSED_DEL) or
               (SType = IMD_COMPRESSED_DEL_ERR);

  if ((Mode = dmNormal)  and IsDeleted) or
     ((Mode = dmDeleted) and not IsDeleted) then
  begin
    if SK then
      Result := True  { silently skip this sector }
    else
    begin
      { Record the mismatch but keep going }
      if Length(Status) > 0 then
        Status[0] := Status[0] or ST0_ABNORMAL_TERM;
      if Length(Status) > 2 then
        Status[2] := Status[2] or ST2_CM;
    end;
  end;
end;

function TImdController.DataCmdChecks(Disk: PImdDisk;
  Head, Cyl: Byte; MFM: Boolean; var Status: array of Byte): Boolean;
begin
  Result := False;

  { Head 1 on a single-sided disk }
  if (Head = 1) and (Disk^.Heads = 1) then
  begin
    if Length(Status) > 0 then
      Status[0] := Status[0] or ST0_ABNORMAL_TERM or ST0_NOT_READY;
    Exit;
  end;

  { Wrong cylinder }
  if Cyl <> Disk^.CurrentTrack.Imd.Data.Cylinder then
  begin
    if Length(Status) > 0 then Status[0] := ST0_ABNORMAL_TERM;
    if Length(Status) > 1 then Status[1] := ST1_ND;
    if Length(Status) > 2 then Status[2] := ST2_WC;
    Exit;
  end;

  { Different head on the same cylinder → re-seek }
  if Head <> Disk^.CurrentTrack.Imd.Data.Head then
    if SeekTrackInternal(Disk, Head, Cyl) = $FF then
    begin
      if Length(Status) > 0 then
        Status[0] := ST0_ABNORMAL_TERM or ST0_EC;
      Exit;
    end;

  { Medium type (FM/MFM) mismatch }
  if not IsCompatibleMedia(@Disk^.CurrentTrack.Imd, MFM) then
  begin
    if Length(Status) > 0 then
      Status[0] := Status[0] or ST0_ABNORMAL_TERM;
    if Length(Status) > 1 then Status[1] := ST1_MA;
    Exit;
  end;

  Result := True;
end;

function TImdController.CheckFileNameInDir(const FileName: string;
  out FoundName: string): Boolean;
var
  SR : TSearchRec;
begin
  FoundName := '';
  Result    := False;

  if FDiskImagesDir = '' then Exit;

  if FindFirst(FDiskImagesDir + DirectorySeparator + '*',
               faAnyFile, SR) <> 0 then Exit;

  repeat
    if ((SR.Attr and faDirectory) = 0) and SameText(SR.Name, FileName) then
    begin
      FoundName := SR.Name;
      Result    := True;
      Break;
    end;
  until FindNext(SR) <> 0;

  FindClose(SR);
end;

function TImdController.IsEntryExcluded(const Name: string): Boolean;
begin
  Result := (Name <> '') and ((Name[1] = '.') or (Name[1] = '_'));
end;

function TImdController.GetFullPath(const FileName: string): string;
begin
  if FDiskImagesDir <> '' then
    Result := FDiskImagesDir + DirectorySeparator + FileName
  else
    Result := '';
end;

function TImdController.IsDriveValid(Drive: Byte): Boolean;
begin
  Result := Drive < MAX_DRIVES;
end;

function TImdController.IsImageMounted(const FileName: string): Boolean;
var
  i : Integer;
begin
  Result := False;
  for i := 0 to MAX_DRIVES - 1 do
    if (FImd.Disks[i].FileHandle <> THandle(-1)) and
       SameText(FImd.Disks[i].ImageName, FileName) then
    begin
      Result := True;
      Exit;
    end;
end;

constructor TImdController.Create;
var
  i : Integer;
begin
  inherited Create;

  FOnDiskChanged := nil;
  FErrorCode     := IMD_ERR_NONE;

  for i := 0 to MAX_DRIVES - 1 do
  begin
    FImd.Disks[i].FileHandle := THandle(-1);
    FImd.Disks[i].ImageName  := '';
    FImd.Disks[i].ReadOnly   := False;
    FImd.Disks[i].Cylinders  := 0;
    FImd.Disks[i].Heads      := 0;
    FImd.Disks[i].Status     := 0;
    InvalidateTrack(@FImd.Disks[i].CurrentTrack.Imd);
  end;

  FImd.DirListing.IsActive := False;
  FDiskImagesDir :=
    CleanDirPath(GetAppConfigDir(False)) + DirectorySeparator + 'k1013';
end;

destructor TImdController.Destroy;
var
  i : Integer;
begin
  for i := 0 to MAX_DRIVES - 1 do
    Unmount(i);
  EndDirListing;
  inherited Destroy;
end;

procedure TImdController.SetDiskImagesDir(const Dir: string);
begin
  EndDirListing;
  FDiskImagesDir := CleanDirPath(Dir);
end;

function TImdController.GetDiskImagesDir: string;
begin
  Result := FDiskImagesDir;
end;

function TImdController.Mount(Drive: Byte; const FileName: string;
  ReadOnly: Boolean;
  out Status: array of Byte): Boolean;
var
  FullPath  : string;
  FoundName : string;
  Handle    : THandle;
  OpenMode  : Word;
begin
  { Initialize default status }
  if Length(Status) > 0 then
  begin
    Status[0] := ST4_NORMAL_TERM;
    Status[1] := 0;
  end;

  Result     := False;
  FErrorCode := IMD_ERR_NONE;

  { Drive already has an image mounted }
  if FImd.Disks[Drive].FileHandle <> THandle(-1) then
  begin
    FErrorCode := IMD_ERR_MOUNTED;
    if Length(Status) > 0 then
    begin
      Status[0] := ST4_ABNORMAL_TERM;
      Status[1] := ST5_DRV_MOUNTED;
    end;
    Exit;
  end;

  { Images directory not configured }
  if FDiskImagesDir = '' then
  begin
    FErrorCode := IMD_ERR_FEATURE_DISABLED;
    if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
    Exit;
  end;

  { Image already mounted on another drive }
  if IsImageMounted(FileName) then
  begin
    FErrorCode := IMD_ERR_MOUNTED;
    if Length(Status) > 0 then
    begin
      Status[0] := ST4_ABNORMAL_TERM;
      Status[1] := ST5_IMG_MOUNTED;
    end;
    Exit;
  end;

  { Invalid file name (empty or too long) }
  if (FileName = '') or (Length(FileName) > MAX_FILE_NAME_LEN) then
  begin
    FErrorCode := IMD_ERR_FILE_NOT_FOUND;
    if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM or ST4_NOT_FOUND;
    Exit;
  end;

  { Look up the file in the images directory }
  if not CheckFileNameInDir(FileName, FoundName) then
  begin
    FErrorCode := IMD_ERR_FILE_NOT_FOUND;
    if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM or ST4_NOT_FOUND;
    Exit;
  end;

  FullPath := GetFullPath(FoundName);

  if ReadOnly then
    OpenMode := fmOpenRead or fmShareDenyNone
  else
    OpenMode := fmOpenReadWrite or fmShareDenyNone;

  Handle := FileOpen(FullPath, OpenMode);
  if Handle = THandle(-1) then
  begin
    FErrorCode := IMD_ERR_FILE_NOT_FOUND;
    if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
    Exit;
  end;

  FImd.Disks[Drive].FileHandle := Handle;
  FImd.Disks[Drive].ImageName  := FoundName;
  FImd.Disks[Drive].ReadOnly   := ReadOnly;
  FImd.Disks[Drive].Status     := 0;
  InvalidateTrack(@FImd.Disks[Drive].CurrentTrack.Imd);

  if ParseDiskImg(@FImd.Disks[Drive]) then
  begin
    FImd.Disks[Drive].Status := ST3_RY;
    if FImd.Disks[Drive].Heads = 2 then
      FImd.Disks[Drive].Status := FImd.Disks[Drive].Status or ST3_TS;
    if ReadOnly then
      FImd.Disks[Drive].Status := FImd.Disks[Drive].Status or ST3_WP
    else
      FImd.Disks[Drive].Status := FImd.Disks[Drive].Status and not ST3_WP;
    Result := True;
    if Assigned(FOnDiskChanged) then FOnDiskChanged(Self);
  end
  else
  begin
    FileClose(Handle);
    FImd.Disks[Drive].FileHandle := THandle(-1);
    FImd.Disks[Drive].ImageName  := '';
    FErrorCode := IMD_ERR_INVALID_IMAGE;
    if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
  end;
end;

function TImdController.Unmount(Drive: Byte): Boolean;
begin
  Result     := False;
  FErrorCode := IMD_ERR_NONE;

  if not IsDriveValid(Drive) then
  begin FErrorCode := IMD_ERR_BAD_DRIVE; Exit; end;

  if FImd.Disks[Drive].FileHandle = THandle(-1) then
  begin FErrorCode := IMD_ERR_NOT_MOUNTED; Exit; end;

  FileClose(FImd.Disks[Drive].FileHandle);
  FImd.Disks[Drive].FileHandle := THandle(-1);
  FImd.Disks[Drive].ImageName  := '';
  FImd.Disks[Drive].Status     := ST3_FT;
  Result := True;
  if Assigned(FOnDiskChanged) then FOnDiskChanged(Self);
end;

function TImdController.IsMounted(Drive: Byte): Boolean;
begin
  Result := IsDriveValid(Drive) and
            (FImd.Disks[Drive].FileHandle <> THandle(-1));
end;

function TImdController.IsReadOnly(Drive: Byte): Boolean;
begin
  Result := IsDriveValid(Drive) and FImd.Disks[Drive].ReadOnly;
end;

function TImdController.GetImageName(Drive: Byte): string;
begin
  if IsDriveValid(Drive) then Result := FImd.Disks[Drive].ImageName
  else                         Result := '';
end;

function TImdController.GetStatus(Drive: Byte): Byte;
begin
  if IsDriveValid(Drive) then Result := FImd.Disks[Drive].Status
  else                         Result := $80;
end;

procedure TImdController.SetDriveStatusBit(Drive: Byte; Status: Byte);
begin
  if IsDriveValid(Drive) then
    FImd.Disks[Drive].Status := FImd.Disks[Drive].Status or Status;
end;

function TImdController.GetErrorCode: Byte;
begin
  Result := FErrorCode;
end;

function TImdController.GetErrorDescription: string;
begin
  case FErrorCode of
    IMD_ERR_NONE             : Result := 'No error';
    IMD_ERR_FEATURE_DISABLED : Result := 'Feature disabled';
    IMD_ERR_FILE_EXISTS      : Result := 'File already exists';
    IMD_ERR_NOT_MOUNTED      : Result := 'No disk mounted';
    IMD_ERR_MOUNTED          : Result := 'Disk already mounted';
    IMD_ERR_FILE_NOT_FOUND   : Result := 'File not found';
    IMD_ERR_READ_ONLY        : Result := 'Disk is read-only';
    IMD_ERR_BAD_DRIVE        : Result := 'Invalid drive number';
    IMD_ERR_WRITE_ERROR      : Result := 'Write error';
    IMD_ERR_INVALID_IMAGE    : Result := 'Invalid or corrupted disk image';
  else
    Result := 'Unknown error (' + IntToStr(FErrorCode) + ')';
  end;
end;

function TImdController.SeekTrack(Drive: Byte; Head, Cyl: Byte): Byte;
begin
  if IsDriveValid(Drive) and IsMounted(Drive) then
    Result := SeekTrackInternal(@FImd.Disks[Drive], Head, Cyl)
  else
    Result := $FF;
end;

procedure TImdController.ReadID(Drive: Byte; MFM: Boolean;
  out Status: array of Byte);
var
  Disk : PImdDisk;
begin
  if not IsDriveValid(Drive) then
  begin
    if Length(Status) > 0 then Status[0] := ST0_ABNORMAL_TERM;
    if Length(Status) > 1 then Status[1] := ST1_ND;
    Exit;
  end;

  Disk := @FImd.Disks[Drive];

  if not IsCompatibleMedia(@Disk^.CurrentTrack.Imd, MFM) then
  begin
    if Length(Status) > 0 then Status[0] := ST0_ABNORMAL_TERM;
    if Length(Status) > 1 then Status[1] := ST1_ND;
    Exit;
  end;

  if Length(Status) > 3 then Status[3] := Disk^.CurrentTrack.Imd.Data.Cylinder;
  if Length(Status) > 4 then Status[4] := Disk^.CurrentTrack.Imd.Data.Head;
  if Length(Status) > 5 then Status[5] := Disk^.CurrentTrack.Imd.Data.Sectors;
  if Length(Status) > 6 then Status[6] := Disk^.CurrentTrack.Imd.Data.Size;
  { Status[0..2] remain ST0_NORMAL_TERM / 0 / 0 }
end;

procedure TImdController.ReadData(Drive: Byte; Buffer: TBytes; Offset: Integer;
  MT, MFM, SK: Boolean;
  Head, Cyl, Sect, NBytes, EOT, DTL: Byte;
  Mode: TDataMode;
  out Status: array of Byte;
  MaxDMASize: Word; DoCopy: Boolean; DMAMem: Pointer);
{
  Buffer layout after return:
    Buffer[Offset]           = IMD sector type byte (informational)
    Buffer[Offset+1 .. +N]   = sector data (N = TrData bytes)

  DMA transfer:
    - Copies sector data to DMAMem if DoCopy=True and within MaxDMASize limit
}
var
  Disk   : PImdDisk;
  Count  : Integer;
  S      : Integer;
  Phys   : Integer;
  SInfo  : PImdSector;
  SType  : Byte;
  TrData : Integer;
  RdSize : Integer;
  i      : Integer;
begin
  FCurrentMaxDMATransfer := MaxDMASize;
  FBytesTransferred      := 0;

  if not IsDriveValid(Drive) then
  begin
    if Length(Status) > 0 then Status[0] := ST0_ABNORMAL_TERM;
    Exit;
  end;

  Disk := @FImd.Disks[Drive];

  if not DataCmdChecks(Disk, Head, Cyl, MFM, Status) then Exit;

  TrData := GetNBytesToTransmit(Disk, NBytes, DTL, Status);
  if TrData = 0 then Exit;

  Count := Disk^.CurrentTrack.Imd.Data.Sectors;
  S     := Sect;

  while S < Count do
  begin
    { Get physical sector index for the requested logical sector }
    Phys := GetPhysicalSector(@Disk^.CurrentTrack.Imd, S);
    if Phys < 0 then
    begin
      if Length(Status) > 0 then Status[0] := Status[0] or ST0_ABNORMAL_TERM;
      if Length(Status) > 1 then Status[1] := ST1_ND;
      Exit;
    end;

    if Length(Status) > 5 then Status[5] := Byte(S);

    SInfo := @Disk^.CurrentTrack.Imd.SectorInfo[Phys];
    SType := SInfo^.SType;

    { Flag CRC / DAM errors }
    if (SType = IMD_NORMAL_ERR)     or (SType = IMD_NORMAL_DEL_ERR) or
       (SType = IMD_COMPRESSED_ERR) or (SType = IMD_COMPRESSED_DEL_ERR) then
    begin
      if Length(Status) > 0 then Status[0] := Status[0] or ST0_ABNORMAL_TERM;
      if Length(Status) > 1 then Status[1] := Status[1] or ST1_DE;
      if Length(Status) > 2 then Status[2] := Status[2] or ST2_DD;
    end;

    if not SkipSector(SK, Mode, SType, Status) then
    begin
      { Bytes to read from file: type + data (or type + fill byte if compressed) }
      if (SType and IMD_TYPE_NORMAL_MASK) <> 0 then
        RdSize := GetSectorSize(NBytes) + 1
      else
        RdSize := 2;

      if FileSeek(Disk^.FileHandle, SInfo^.Index, soFromBeginning) < 0 then
      begin
        if Length(Status) > 0 then
          Status[0] := Status[0] or ST0_ABNORMAL_TERM or ST0_EC;
        Break;
      end
      else if FileRead(Disk^.FileHandle, Buffer[Offset], RdSize) <> RdSize then
      begin
        if Length(Status) > 0 then
          Status[0] := Status[0] or ST0_ABNORMAL_TERM or ST0_EC;
        Break;
      end
      else
      begin
        { Expand compressed sector: fill Buffer[Offset+2..] with fill byte }
        if (SType and IMD_TYPE_NORMAL_MASK) = 0 then
          for i := 2 to GetSectorSize(NBytes) do
            Buffer[Offset + i] := Buffer[Offset + 1];

        { DMA transfer: copy sector data to memory if within limits }
        if DoCopy and (FBytesTransferred + TrData <= FCurrentMaxDMATransfer) then
        begin
          Move(Buffer[Offset + 1], DMAMem^, TrData);
          DMAMem := Pointer(NativeUInt(DMAMem) + TrData);
          Inc(FBytesTransferred, TrData);
        end;
      end;

      { Abort on bad CRC or DAM errors }
      if (Length(Status) > 0) and ((Status[0] and ST0_ABNORMAL_TERM) <> 0) then
        Break;
    end;

    { Stop at end-of-track sector }
    if Byte(S) = EOT then
    begin
      if Length(Status) > 0 then Status[0] := Status[0] or ST0_ABNORMAL_TERM;
      if Length(Status) > 1 then Status[1] := Status[1] or ST1_EN;
      Break;
    end;

    Inc(S);
  end;

  { EOT sector not found in cylinder }
  if S = Count then
  begin
    if Length(Status) > 0 then Status[0] := Status[0] or ST0_ABNORMAL_TERM;
    if Length(Status) > 1 then Status[1] := Status[1] or ST1_ND;
  end;
end;

procedure TImdController.WriteData(Drive: Byte; Buffer: TBytes; Offset: Integer;
  MT, MFM, SK: Boolean;
  Head, Cyl, Sect, NBytes, EOT, DTL: Byte;
  Mode: TDataMode;
  out Status: array of Byte;
  MaxDMASize: Word; DoCopy: Boolean; DMAMem: Pointer);
{
  Buffer layout expected from caller:
    Buffer[Offset]           = reserved (will be overwritten with sector type)
    Buffer[Offset+1 .. +N]   = data to write (N = TrData bytes)

  DMA transfer:
    - Copies memory data to buffer if DoCopy=True and within MaxDMASize limit
}
var
  Disk   : PImdDisk;
  Count  : Integer;
  S      : Integer;
  Phys   : Integer;
  SInfo  : PImdSector;
  TrData : Integer;
  WrSize : Integer;
begin
  FCurrentMaxDMATransfer := MaxDMASize;
  FBytesTransferred      := 0;

  if not IsDriveValid(Drive) then
  begin
    if Length(Status) > 0 then Status[0] := ST0_ABNORMAL_TERM;
    Exit;
  end;

  Disk := @FImd.Disks[Drive];

  if Disk^.ReadOnly then
  begin
    if Length(Status) > 0 then Status[0] := ST0_ABNORMAL_TERM;
    if Length(Status) > 1 then Status[1] := ST1_NW;
    Exit;
  end;

  if not DataCmdChecks(Disk, Head, Cyl, MFM, Status) then Exit;

  TrData := GetNBytesToTransmit(Disk, NBytes, DTL, Status);
  if TrData = 0 then Exit;

  Count := Disk^.CurrentTrack.Imd.Data.Sectors;
  S     := Sect;

  while S < Count do
  begin
    Phys := GetPhysicalSector(@Disk^.CurrentTrack.Imd, S);
    if Phys < 0 then
    begin
      if Length(Status) > 0 then Status[0] := Status[0] or ST0_ABNORMAL_TERM;
      if Length(Status) > 1 then Status[1] := ST1_ND;
      Exit;
    end;

    if Length(Status) > 5 then Status[5] := Byte(S);

    SInfo := @Disk^.CurrentTrack.Imd.SectorInfo[Phys];

    { Expand compressed sector before writing }
    if (SInfo^.SType and IMD_TYPE_NORMAL_MASK) = 0 then
      if not UncompressSector(Disk, Phys) then
      begin
        if Length(Status) > 0 then
          Status[0] := Status[0] or ST0_ABNORMAL_TERM or ST0_EC;
        Exit;
      end;

    { Seek to the sector position (index may have changed after expansion) }
    if FileSeek(Disk^.FileHandle, SInfo^.Index, soFromBeginning) < 0 then
    begin
      if Length(Status) > 0 then
        Status[0] := Status[0] or ST0_ABNORMAL_TERM or ST0_EC;
      Break;
    end;

    { Set type byte: normal or deleted-normal }
    if Mode = dmNormal then
      Buffer[Offset] := IMD_NORMAL
    else
      Buffer[Offset] := IMD_NORMAL_DEL;

    { DMA transfer: copy memory data to buffer before writing to file }
    if DoCopy and (FBytesTransferred + TrData <= FCurrentMaxDMATransfer) then
    begin
      Move(DMAMem^, Buffer[Offset + 1], TrData);
      DMAMem := Pointer(NativeUInt(DMAMem) + TrData);
    end;

    { Write type byte + data to file }
    WrSize := TrData + 1;
    if FileWrite(Disk^.FileHandle, Buffer[Offset], WrSize) <> WrSize then
    begin
      if Length(Status) > 0 then
        Status[0] := Status[0] or ST0_ABNORMAL_TERM or ST0_EC;
      Break;
    end;

    { Update in-memory sector type }
    SInfo^.SType := Buffer[Offset];

    { Count bytes transferred after a successful write }
    if DoCopy and (FBytesTransferred + TrData <= FCurrentMaxDMATransfer) then
      Inc(FBytesTransferred, TrData);

    if Byte(S) = EOT then
    begin
      if Length(Status) > 0 then Status[0] := Status[0] or ST0_ABNORMAL_TERM;
      if Length(Status) > 1 then Status[1] := Status[1] or ST1_EN;
      Break;
    end;

    Inc(S);
  end;

  if S = Count then
  begin
    if Length(Status) > 0 then Status[0] := Status[0] or ST0_ABNORMAL_TERM;
    if Length(Status) > 1 then Status[1] := Status[1] or ST1_ND;
  end;
end;

procedure TImdController.FormatTrack(Drive: Byte; Buffer: TBytes; MFM: Boolean;
  Head, NSect, NBytes, Filler: Byte;
  out Status: array of Byte;
  MaxDMASize: Word; DoCopy: Boolean; DMAMem: Pointer);
{
  Buffer[0..NSect*4-1] contains NSect TFormatBuf entries supplied by the host.
  Each entry describes one sector in physical order: [Cylinder, Head, Sector, NBytes].

  NOTE: only in-place formatting is supported (same number of sectors and sector
  size as the existing image). Changing the geometry would require rewriting the
  entire image file.

  DMA transfer:
    - Copies memory data to format buffer if DoCopy=True and within MaxDMASize limit
}
var
  Disk        : PImdDisk;
  S           : Integer;
  FmtBuf      : TFormatBuf;
  SInfo       : PImdSector;
  TrData      : Integer;
  TransferLen : Integer;
  WrBuf       : TBytes;
  Cyl         : Byte;
  i           : Integer;
begin
  FCurrentMaxDMATransfer := MaxDMASize;
  FBytesTransferred      := 0;

  if not IsDriveValid(Drive) then
  begin
    if Length(Status) > 0 then Status[0] := ST0_ABNORMAL_TERM or ST0_EC;
    if Length(Status) > 1 then Status[1] := ST1_DM;
    Exit;
  end;

  Disk := @FImd.Disks[Drive];

  if (Head = 1) and (Disk^.Heads = 1) then
  begin
    if Length(Status) > 0 then
      Status[0] := Status[0] or ST0_ABNORMAL_TERM or ST0_NOT_READY;
    Exit;
  end;

  if Disk^.ReadOnly then
  begin
    if Length(Status) > 0 then Status[0] := ST0_ABNORMAL_TERM;
    if Length(Status) > 1 then Status[1] := ST1_NW;
    Exit;
  end;

  { Only same-geometry format is supported }
  if (NBytes <> Disk^.CurrentTrack.Imd.Data.Size) or
     (NSect  <> Disk^.CurrentTrack.Imd.Data.Sectors) then
  begin
    if Length(Status) > 0 then Status[0] := ST0_ABNORMAL_TERM;
    if Length(Status) > 1 then Status[1] := ST1_MA;
    Exit;
  end;

  Cyl := Disk^.CurrentTrack.Imd.Data.Cylinder;

  if SeekTrackInternal(Disk, Head, Cyl) = $FF then
  begin
    if Length(Status) > 0 then
      Status[0] := Status[0] or ST0_ABNORMAL_TERM or ST0_EC;
    Exit;
  end;

  if not IsCompatibleMedia(@Disk^.CurrentTrack.Imd, MFM) then
  begin
    if Length(Status) > 0 then Status[0] := ST0_ABNORMAL_TERM;
    if Length(Status) > 1 then Status[1] := ST1_MA;
    Exit;
  end;

  TrData := GetSectorSize(NBytes);

  { Copy format buffer from memory if within DMA limits }
  if DoCopy and
     (FBytesTransferred + NSect * SizeOf(TFormatBuf) <= FCurrentMaxDMATransfer) then
  begin
    Move(DMAMem^, Buffer[0], NSect * SizeOf(TFormatBuf));
    Inc(FBytesTransferred, NSect * SizeOf(TFormatBuf));
  end;

  S := 0;
  while S < NSect do
  begin
    Move(Buffer[S * SizeOf(TFormatBuf)], FmtBuf, SizeOf(TFormatBuf));

    if Length(Status) > 5 then Status[5] := FmtBuf.Sector;

    SInfo := @Disk^.CurrentTrack.Imd.SectorInfo[S];

    if FileSeek(Disk^.FileHandle, SInfo^.Index, soFromBeginning) < 0 then
    begin
      if Length(Status) > 0 then
        Status[0] := Status[0] or ST0_ABNORMAL_TERM or ST0_EC;
      Break;
    end;

    if (Cyl    <> FmtBuf.Cylinder) or
       (Head   <> FmtBuf.Head)     or
       (NBytes <> FmtBuf.NBytes)   then
    begin
      if Length(Status) > 0 then Status[0] := Status[0] or ST0_ABNORMAL_TERM;
      if Length(Status) > 1 then Status[1] := ST1_MA;
      Break;
    end;

    Disk^.CurrentTrack.Imd.SectorMap[S] := FmtBuf.Sector;

    if (SInfo^.SType and IMD_TYPE_NORMAL_MASK) <> 0 then
    begin
      TransferLen  := TrData;
      SInfo^.SType := IMD_NORMAL;
    end
    else
    begin
      TransferLen  := 1;
      SInfo^.SType := IMD_COMPRESSED;
    end;

    SetLength(WrBuf, TransferLen + 1);
    WrBuf[0] := SInfo^.SType;
    for i := 1 to TransferLen do WrBuf[i] := Filler;

    if FileWrite(Disk^.FileHandle, WrBuf[0], TransferLen + 1) <>
       TransferLen + 1 then
    begin
      if Length(Status) > 0 then
        Status[0] := Status[0] or ST0_ABNORMAL_TERM or ST0_EC;
      Break;
    end;

    Inc(S);
  end;

  { All sectors formatted → report end-of-cylinder }
  if S = NSect then
    if Length(Status) > 1 then Status[1] := Status[1] or ST1_EN;

  { If no error, flush the updated sector map back to the image file }
  if (Length(Status) = 0) or
     ((Status[0] and ST0_ABNORMAL_TERM) = 0) then
  begin
    if FileSeek(Disk^.FileHandle,
                Disk^.CurrentTrack.TrackIndex + SizeOf(TImdData),
                soFromBeginning) >= 0 then
      FileWrite(Disk^.FileHandle,
                Disk^.CurrentTrack.Imd.SectorMap[0], NSect);
  end;
end;

function TImdController.NewImage(const FileName: string;
  Heads, Tracks, Sectors, BPS: Byte;
  Filler: Byte; Compressed: Boolean;
  out Status: array of Byte): Boolean;
const
  HEADER_FMT = 'IMD 1.18: %s'#$0D#$0A'Generated by KIM-1 Simulator'#$1A;
var
  FullPath    : string;
  Handle      : THandle;
  HeaderStr   : AnsiString;
  SectMap     : array[0..254] of Byte;
  TrackInfo   : TImdData;
  SectData    : TBytes;
  SectDataLen : Integer;
  S, Cyl, Hd : Integer;
FoundName   : string;
begin
  { Initialize default status }
  if Length(Status) > 0 then
  begin
    Status[0] := ST4_NORMAL_TERM;
    Status[1] := 0;
  end;

  Result     := False;
  FErrorCode := IMD_ERR_NONE;

  if FDiskImagesDir = '' then
  begin
    if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
    FErrorCode := IMD_ERR_FEATURE_DISABLED;
    Exit;
  end;

  if BPS >= NUM_SECTOR_SIZES then
  begin
    if Length(Status) > 0 then
    begin
      Status[0] := ST4_ABNORMAL_TERM or ST4_BAD_PARAM;
      Status[1] := 0;
    end;
    FErrorCode := IMD_ERR_WRITE_ERROR;
    Exit;
  end;

  if Sectors = 0 then
  begin
    if Length(Status) > 0 then
    begin
      Status[0] := ST4_ABNORMAL_TERM or ST4_BAD_PARAM;
      Status[1] := 0;
    end;
    FErrorCode := IMD_ERR_WRITE_ERROR;
    Exit;
  end;

  if CheckFileNameInDir(FileName, FoundName) then
  begin
    if Length(Status) > 0 then
    begin
      Status[0] := ST4_ABNORMAL_TERM;
      Status[1] := ST5_IMG_EXISTS;
    end;
    FErrorCode := IMD_ERR_FILE_EXISTS;
    Exit;
  end;

  FullPath := GetFullPath(FileName);
  Handle   := FileCreate(FullPath);
  if Handle = THandle(-1) then
  begin
    if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
    FErrorCode := IMD_ERR_WRITE_ERROR;
    Exit;
  end;

  try
    { Write file header }
    HeaderStr := Format(HEADER_FMT, [FormatDateTime('dd/mm/yy hh:nn:ss', Now)]);
    if FileWrite(Handle, HeaderStr[1], Length(HeaderStr)) <>
       Length(HeaderStr) then
    begin
      if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
      FErrorCode := IMD_ERR_WRITE_ERROR;
      Exit;
    end;

    { Flat sector map: 0, 1, 2, ..., Sectors-1 }
    for S := 0 to Sectors - 1 do SectMap[S] := Byte(S);

    { Track descriptor template }
    TrackInfo.Mode    := 3;      { 500 kbps MFM }
    TrackInfo.Sectors := Sectors;
    TrackInfo.Size    := BPS;

    { Sector payload template }
    if Compressed then
    begin
      SectDataLen := 2;
      SetLength(SectData, 2);
      SectData[0] := IMD_COMPRESSED;
      SectData[1] := Filler;
    end
    else
    begin
      SectDataLen := GetSectorSize(BPS) + 1;
      SetLength(SectData, SectDataLen);
      SectData[0] := IMD_NORMAL;
      for S := 1 to SectDataLen - 1 do SectData[S] := Filler;
    end;

    { Write all tracks }
    for Cyl := 0 to Tracks - 1 do
      for Hd := 0 to Heads - 1 do
      begin
        TrackInfo.Cylinder := Byte(Cyl);
        TrackInfo.Head     := Byte(Hd);

        { Track header }
        if FileWrite(Handle, TrackInfo, SizeOf(TImdData)) <>
           SizeOf(TImdData) then
        begin
          if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
          FErrorCode := IMD_ERR_WRITE_ERROR;
          Exit;
        end;

        { Sector-number map }
        if FileWrite(Handle, SectMap[0], Sectors) <> Sectors then
        begin
          if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
          FErrorCode := IMD_ERR_WRITE_ERROR;
          Exit;
        end;

        { One payload block per sector }
        for S := 0 to Sectors - 1 do
          if FileWrite(Handle, SectData[0], SectDataLen) <> SectDataLen then
          begin
            if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
            FErrorCode := IMD_ERR_WRITE_ERROR;
            Exit;
          end;
      end;

    Result := True;
  finally
    FileClose(Handle);
    { Remove partial file on error }
    if not Result then DeleteFile(FullPath);
  end;
end;

function TImdController.ImageCopyOrRename(const Source, Dest: string;
  Operation: TImageOperation; Overwrite: Boolean;
  out Status: array of Byte): Boolean;
var
  FoundSource  : string;
  FoundDest    : string;
  SourceHandle : THandle;
  DestHandle   : THandle;
  Buf          : array[0..IMD_COPY_BUFFER_SIZE - 1] of Byte;
  BytesRead    : Integer;
begin
  if Length(Status) > 0 then
  begin
    Status[0] := ST4_NORMAL_TERM;
    Status[1] := 0;
  end;

  Result     := False;
  FErrorCode := IMD_ERR_NONE;

  { Source and destination names must differ }
  if SameText(Source, Dest) then
  begin
    if Length(Status) > 0 then
    begin
      Status[0] := ST4_ABNORMAL_TERM;
      Status[1] := ST5_IMG_EXISTS;
    end;
    FErrorCode := IMD_ERR_FILE_EXISTS;
    Exit;
  end;

  { Source file must exist }
  if not CheckFileNameInDir(Source, FoundSource) then
  begin
    if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM or ST4_NOT_FOUND;
    FErrorCode := IMD_ERR_FILE_NOT_FOUND;
    Exit;
  end;

  { Resolve the destination name; FoundDest is empty if it does not exist }
  CheckFileNameInDir(Dest, FoundDest);

  { Source image must not be mounted }
  if IsImageMounted(FoundSource) then
  begin
    if Length(Status) > 0 then
    begin
      Status[0] := ST4_ABNORMAL_TERM;
      Status[1] := ST5_IMG_MOUNTED;
    end;
    FErrorCode := IMD_ERR_MOUNTED;
    Exit;
  end;

  { Destination image must not be mounted on another drive }
  if IsImageMounted(FoundDest) then
  begin
    if Length(Status) > 0 then
    begin
      Status[0] := ST4_ABNORMAL_TERM;
      Status[1] := ST5_IMG2_MOUNTED;
    end;
    FErrorCode := IMD_ERR_MOUNTED;
    Exit;
  end;

  { Rename never allows an existing destination; copy only when Overwrite=False }
  if ((Operation = ioRename) or not Overwrite) and (FoundDest <> '') then
  begin
    if Length(Status) > 0 then
    begin
      Status[0] := ST4_ABNORMAL_TERM;
      Status[1] := ST5_IMG_EXISTS;
    end;
    FErrorCode := IMD_ERR_FILE_EXISTS;
    Exit;
  end;

  case Operation of

    ioRename:
      begin
        if RenameFile(GetFullPath(FoundSource), GetFullPath(Dest)) then
        begin
          if Length(Status) > 0 then
          begin
            Status[0] := ST4_NORMAL_TERM;
            Status[1] := 0;
          end;
          Result := True;
        end
        else
        begin
          if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
          FErrorCode := IMD_ERR_WRITE_ERROR;
        end;
      end;

    ioCopy:
      begin
        SourceHandle := FileOpen(GetFullPath(FoundSource),
                                 fmOpenRead or fmShareDenyNone);
        if SourceHandle = THandle(-1) then
        begin
          if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM or ST4_NOT_FOUND;
          FErrorCode := IMD_ERR_FILE_NOT_FOUND;
          Exit;
        end;

        DestHandle := FileCreate(GetFullPath(Dest));
        if DestHandle = THandle(-1) then
        begin
          FileClose(SourceHandle);
          if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
          FErrorCode := IMD_ERR_WRITE_ERROR;
          Exit;
        end;

        try
          repeat
            BytesRead := FileRead(SourceHandle, Buf, SizeOf(Buf));
            if BytesRead > 0 then
              if FileWrite(DestHandle, Buf, BytesRead) <> BytesRead then
              begin
                if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
                FErrorCode := IMD_ERR_WRITE_ERROR;
                Exit;
              end;
          until BytesRead = 0;
          Result := True;
        finally
          FileClose(SourceHandle);
          FileClose(DestHandle);
          if not Result then DeleteFile(GetFullPath(Dest));
        end;
      end;

  end; { case }
end;

function TImdController.ImageCopy(const Source, Dest: string;
  Overwrite: Boolean; out Status: array of Byte): Boolean;
begin
  Result := ImageCopyOrRename(Source, Dest, ioCopy, Overwrite, Status);
end;

function TImdController.ImageRename(const Source, Dest: string;
  out Status: array of Byte): Boolean;
begin
  Result := ImageCopyOrRename(Source, Dest, ioRename, {Overwrite=}False, Status);
end;

function TImdController.ImageErase(const FileName: string;
  out Status: array of Byte): Boolean;
var
  FoundName : string;
begin
  if Length(Status) > 0 then
  begin
    Status[0] := ST4_NORMAL_TERM;
    Status[1] := 0;
  end;

  Result     := False;
  FErrorCode := IMD_ERR_NONE;

  if not CheckFileNameInDir(FileName, FoundName) then
  begin
    if Length(Status) > 0 then Status[0] := ST4_NOT_FOUND;
    FErrorCode := IMD_ERR_FILE_NOT_FOUND;
    Exit;
  end;

  if IsImageMounted(FoundName) then
  begin
    if Length(Status) > 0 then
    begin
      Status[0] := ST4_ABNORMAL_TERM;
      Status[1] := Status[1] or ST5_IMG_MOUNTED;
    end;
    FErrorCode := IMD_ERR_MOUNTED;
    Exit;
  end;

  if DeleteFile(GetFullPath(FoundName)) then
  begin
    if Length(Status) > 0 then
    begin
      Status[0] := ST4_NORMAL_TERM;
      Status[1] := 0;
    end;
    Result := True;
  end
  else
  begin
    if Length(Status) > 0 then Status[0] := ST4_ABNORMAL_TERM;
    FErrorCode := IMD_ERR_WRITE_ERROR;
  end;
end;

procedure TImdController.InitDirListing;
begin
  EndDirListing;
end;

function TImdController.NextDirEntry(out FileName: string): Boolean;
begin
  Result   := False;
  FileName := '';

  if FDiskImagesDir = '' then Exit;

  if not FImd.DirListing.IsActive then
  begin
    FImd.DirListing.IsActive :=
      FindFirst(FDiskImagesDir + DirectorySeparator + '*',
                faAnyFile, FImd.DirListing.SearchRec) = 0;
    if not FImd.DirListing.IsActive then Exit;
  end
  else
  begin
    if FindNext(FImd.DirListing.SearchRec) <> 0 then
    begin
      FindClose(FImd.DirListing.SearchRec);
      FImd.DirListing.IsActive := False;
      Exit;
    end;
  end;

  while ((FImd.DirListing.SearchRec.Attr and faDirectory) <> 0) or
        IsEntryExcluded(FImd.DirListing.SearchRec.Name) do
  begin
    if FindNext(FImd.DirListing.SearchRec) <> 0 then
    begin
      FindClose(FImd.DirListing.SearchRec);
      FImd.DirListing.IsActive := False;
      Exit;
    end;
  end;

  FileName := FImd.DirListing.SearchRec.Name;
  Result   := True;
end;

procedure TImdController.EndDirListing;
begin
  if FImd.DirListing.IsActive then
  begin
    FindClose(FImd.DirListing.SearchRec);
    FImd.DirListing.IsActive := False;
  end;
end;

function TImdController.SaveConfig: Boolean;
var
  ConfigFile : TextFile;
  i          : Integer;
begin
  Result     := False;
  FErrorCode := IMD_ERR_NONE;

  if FDiskImagesDir = '' then Exit;

  if not ForceDirectories(FDiskImagesDir) then
  begin FErrorCode := IMD_ERR_WRITE_ERROR; Exit; end;

  try
    AssignFile(ConfigFile, GetFullPath(CONFIG_FILE));
    Rewrite(ConfigFile);
    for i := 0 to MAX_DRIVES - 1 do
      if FImd.Disks[i].FileHandle <> THandle(-1) then
      begin
        if FImd.Disks[i].ReadOnly then
          WriteLn(ConfigFile, IntToStr(i) + ':' + FImd.Disks[i].ImageName + ':R')
        else
          WriteLn(ConfigFile, IntToStr(i) + ':' + FImd.Disks[i].ImageName);
      end;
    CloseFile(ConfigFile);
    Result := True;
  except
    FErrorCode := IMD_ERR_WRITE_ERROR;
  end;
end;

function TImdController.LoadConfig: Boolean;
{
  Expected line format:
    drive:imagename[:R]
  where drive is a single digit and R (or r) marks read-only.
}
var
  ConfigFile      : TextFile;
  ConfigPath      : string;
  Line            : string;
  Col1, Col2      : Integer;
  Drive           : Integer;
  FileName        : string;
  ReadOnly        : Boolean;
  Tail, Flag      : string;
  Status          : array of Byte;
begin
  Status := nil;
  Result := True;
  if FDiskImagesDir = '' then Exit;

  ConfigPath := GetFullPath(CONFIG_FILE);
  if not FileExists(ConfigPath) then Exit;

  try
    AssignFile(ConfigFile, ConfigPath);
    Reset(ConfigFile);
    try
      while not Eof(ConfigFile) do
      begin
        ReadLn(ConfigFile, Line);
        Line := Trim(Line);

        { Skip blank lines and comments }
        if (Line = '') or (Line[1] = '#') then Continue;

        { First colon separates drive number from image name }
        Col1 := Pos(':', Line);
        if Col1 < 2 then Continue;

        Drive := StrToIntDef(Trim(Copy(Line, 1, Col1 - 1)), -1);
        if (Drive < 0) or (Drive >= MAX_DRIVES) then Continue;

        { Look for an optional second colon (read-only flag) }
        Tail := Copy(Line, Col1 + 1, MaxInt);
        Col2 := Pos(':', Tail);
        if Col2 > 0 then
        begin
          FileName := Trim(Copy(Tail, 1, Col2 - 1));
          Flag     := Trim(Copy(Tail, Col2 + 1, MaxInt));
          ReadOnly := (Flag <> '') and (UpCase(Flag[1]) = 'R');
        end
        else
        begin
          FileName := Trim(Tail);
          ReadOnly := False;
        end;

        if FileName <> '' then
          Mount(Byte(Drive), FileName, ReadOnly, Status);
      end;
    finally
      CloseFile(ConfigFile);
    end;
  except
    FErrorCode := IMD_ERR_FILE_NOT_FOUND;
    Result := False;
  end;
end;

end.
