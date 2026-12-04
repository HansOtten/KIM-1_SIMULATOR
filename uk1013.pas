{
  MIT License

  KIM-1 Simulator Copyright (c) 2019, 2026 Hans Otten
  This file Copyright (c) 2026 Eduardo Casino

  K-1013 Floppy Disk Controller emulation for KIM-1
  Based on fdc.c from kim-1-programmable-memory-card firmware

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

unit uk1013;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, uimd;

{$I uimd.inc}
{$I uk1013.inc}

{ Must match the number of AddCmd / AddExt calls in BuildCommandTable /
  BuildExtCommandTable exactly. Update both the constant and the table body
  together whenever a command is added or removed. }
const
  CMD_TABLE_COUNT     = 12;
  EXT_CMD_TABLE_COUNT = 11;

type
  TK1013FDC = class
  private
    type
      TCommandProc  = procedure of object;
      TPostAction   = (paIdle, paIdleIRQ, paStatus, paStatusIRQ, paHandled);
      TCommandEntry = record
        Opcode : Byte;
        Name   : string[16];
        CmdLen : Byte;
        ResLen : Byte;
        Exec   : TCommandProc;
        Post   : TPostAction;
      end;

      TExtCommandEntry = record
        SubCmd  : Byte;
        Name    : string[16];
        NeedDMA : Boolean;  { True = return ST4_BAD_PARAM when DMAAddr = 0 }
        Exec    : TCommandProc;
      end;

  private
    FEnabled      : Boolean;
    FOptionSwitch : Boolean;
    FUserBlock    : Word;
    FSystemBlock  : Word;
    FImd          : TImdController;
    FMemory       : PByte;

    FHSR     : Byte;  { Hardware Status / Control Register }
    FDAR     : Byte;  { DMA Address Register }
    FDBR     : Byte;  { Debug Register }
    FMSR     : Byte;  { Main Status Register }
    FUDR     : Byte;  { uPD765 Data Register }
    FLastUDR : Byte;  { Last value written to / read from the UDR }

    FState           : TFDCState;
    FCommand         : TFDCCommand;
    FInterrupt       : Byte;  { Bitmask: bit 0 = attention, bit 1 = command-done }
    FInterruptResult : array[0..1] of Byte;
    FMountIndex      : Byte;
    FBuffer          : TBytes;

    FCommandTable    : array[0..CMD_TABLE_COUNT - 1]     of TCommandEntry;
    FExtCommandTable : array[0..EXT_CMD_TABLE_COUNT - 1] of TExtCommandEntry;
    FExtDMAAddr      : Word;  { latched in ExecExtended before dispatching }

    function  GetDMAAddress: Word;
    function  IsDriveMounted(Drive: Byte): Boolean;
    function  CalcMaxDMASize(DMAAddr: Word): Word;
    procedure InitDataResult(Head, Drive, Cyl, Sect, NBytes: Byte);
    procedure SetST0DriveError;
    procedure SetST0DMAError;

    procedure SetReady;
    procedure SetNotReady;
    procedure SetBusy;
    procedure SetNotBusy;

    procedure ExecSpecify;
    procedure ExecSenseDrive;
    procedure SeekImpl(IsRecalibrate: Boolean);
    procedure ExecSeek;
    procedure ExecRecalibrate;
    procedure ExecSenseInt;
    procedure ExecReadID;
    procedure ExecSectorOp;
    procedure ExecFormatTrack;
    procedure ExecExtended;

    { Extended command handlers — called via FExtCommandTable dispatch }
    procedure ExecExtDir;
    procedure ExecExtNxt;
    procedure ExecExtMountStart;
    procedure ExecExtNextMount;
    procedure ExecExtMount;
    procedure ExecExtUnmount;
    procedure ExecExtNew;
    procedure ExecExtErase;
    procedure ExecExtCopy;
    procedure ExecExtMove;
    procedure ExecExtSave;

    procedure ReadStringPair(BaseAddr: Word; out First, Second: string);

    procedure BuildCommandTable;
    procedure BuildExtCommandTable;
    function  FindCommand(Opcode: Byte): Integer;
    function  FindExtCommand(SubCmd: Byte): Integer;
    procedure ApplyPostAction(Post: TPostAction; ResLen: Byte);
    procedure ExecuteCommand;
    procedure GetNextCommandByte;
    procedure GetNextResultByte;
    procedure RaiseInterrupt;
    procedure ClearInterrupt(IntMask: Byte);

    procedure HandleUDRRead;
    procedure HandleUDRWrite(Value: Byte);

    function  ReadStringFromMem(Mem: PByte; Addr: Word): string;
    procedure WriteStringToMem(Mem: PByte; Addr: Word; const S: string);

  public
    constructor Create;
    destructor  Destroy; override;

    procedure SetEnabled(AEnabled: Boolean);
    function  IsEnabled: Boolean;

    procedure SetOptionSwitch(AEnabled: Boolean);
    function  GetOptionSwitch: Boolean;

    procedure SetUserBlock(Addr: Word);
    function  GetUserBlock: Word;
    procedure SetSystemBlock(Addr: Word);
    function  GetSystemBlock: Word;

    procedure SetMemoryPointer(Mem: PByte);

    function  ReadRegister(Offset: Word): Byte;
    procedure WriteRegister(Offset: Word; Value: Byte);

    { The IMD controller is injected as TObject to avoid circular unit
      dependencies; callers must pass a valid TImdController instance }
    procedure SetImdController(Imd: TObject);
    function  GetImdController: TObject;

    function  GetLastUDR: Byte;
    function  GetInternalHSR: Byte;
    function  GetInternalMSR: Byte;
  end;

implementation

constructor TK1013FDC.Create;
begin
  inherited;

  FEnabled      := False;
  FOptionSwitch := False;
  FUserBlock    := 0;
  FSystemBlock  := 0;
  FImd          := nil;
  FMemory       := nil;

  FHSR     := FDC_IRQREQ_FLAG;
  FDAR     := 0;
  FDBR     := 0;
  FMSR     := RQM_FLAG;
  FUDR     := 0;
  FLastUDR := 0;

  FState      := fdcIdle;
  FInterrupt  := 0;
  FMountIndex := 0;

  SetLength(FBuffer, MAX_SECTOR_SIZE + 4);
  BuildCommandTable;
  BuildExtCommandTable;
end;

destructor TK1013FDC.Destroy;
begin
  inherited;
end;

function TK1013FDC.ReadStringFromMem(Mem: PByte; Addr: Word): string;
var
  i : Word;
begin
  Result := '';
  i := Addr;
  while Mem[i] <> 0 do
  begin
    Result := Result + Chr(Mem[i]);
    Inc(i);
  end;
end;

procedure TK1013FDC.WriteStringToMem(Mem: PByte; Addr: Word; const S: string);
var
  i : Integer;
begin
  for i := 1 to Length(S) do
  begin
    Mem[Addr] := Ord(S[i]);
    Inc(Addr);
  end;
  Mem[Addr] := 0;
end;

procedure TK1013FDC.ReadStringPair(BaseAddr: Word; out First, Second: string);
{ Reads two consecutive NUL-terminated strings from FMemory starting at BaseAddr }
begin
  First  := ReadStringFromMem(FMemory, BaseAddr);
  Second := ReadStringFromMem(FMemory, BaseAddr + Word(Length(First)) + 1);
end;

function TK1013FDC.GetDMAAddress: Word;
{
  FDAR layout:
    Bit 7    (FDC_SYSTEM_FLAG): 1 = system block, 0 = user block
    Bit 6    (FDC_ODD_FLAG):    selects odd 4 KB bank within the 8 KB block
    Bits 6:0 (FDC_ADDR_MASK):   page address, shifted left 6 to form byte offset

  Returns 0 when the ODD/EVEN bank flag contradicts the computed address,
  signalling an invalid DMA address to the caller.
}
var
  BaseAddr  : Word;
  Addr      : Word;
  IsAligned : Boolean;
begin
  if (FDAR and FDC_SYSTEM_FLAG) <> 0 then
    BaseAddr := FSystemBlock
  else
    BaseAddr := FUserBlock;

  Addr      := BaseAddr + ((FDAR and FDC_ADDR_MASK) shl 6);
  IsAligned := (BaseAddr mod $2000) = 0;

  if IsAligned then
  begin
    if (Addr < BaseAddr + $1000) and ((FDAR and FDC_ODD_FLAG) <> 0) then Exit(0);
    if (Addr >= BaseAddr + $1000) and ((FDAR and FDC_ODD_FLAG) = 0) then Exit(0);
  end
  else
  begin
    if (Addr < BaseAddr + $1000) and ((FDAR and FDC_ODD_FLAG) = 0) then Exit(0);
    if (Addr >= BaseAddr + $1000) and ((FDAR and FDC_ODD_FLAG) <> 0) then Exit(0);
    Addr := Addr xor $1000;
  end;

  Result := Addr;
end;

function TK1013FDC.CalcMaxDMASize(DMAAddr: Word): Word;
var
  BaseAddr : Word;
begin
  if (FDAR and FDC_SYSTEM_FLAG) <> 0 then
    BaseAddr := FSystemBlock
  else
    BaseAddr := FUserBlock;

  Result := BaseAddr + $2000 - DMAAddr;
  if ((BaseAddr mod $2000) <> 0) and (DMAAddr < BaseAddr + $1000) then
    Result := Result - $1000;
end;

function TK1013FDC.IsDriveMounted(Drive: Byte): Boolean;
begin
  Result := (FImd <> nil) and FImd.IsMounted(Drive);
end;

procedure TK1013FDC.InitDataResult(Head, Drive, Cyl, Sect, NBytes: Byte);
begin
  FCommand.Cmd[0] := ST0_NORMAL_TERM or (Head shl 2) or Drive;
  FCommand.Cmd[1] := 0;
  FCommand.Cmd[2] := 0;
  FCommand.Cmd[3] := Cyl;
  FCommand.Cmd[4] := Head;
  FCommand.Cmd[5] := Sect;
  FCommand.Cmd[6] := NBytes;
end;

procedure TK1013FDC.SetST0DriveError;
begin
  FCommand.Cmd[0] := ST0_ABNORMAL_TERM or ST0_EC;
end;

procedure TK1013FDC.SetST0DMAError;
begin
  FCommand.Cmd[0] := ST0_ABNORMAL_TERM or ST0_EC;
  FCommand.Cmd[1] := ST1_DM;
end;

procedure TK1013FDC.SetReady;
begin
  FMSR := FMSR or RQM_FLAG;
end;

procedure TK1013FDC.SetNotReady;
begin
  FMSR := FMSR and not RQM_FLAG;
end;

procedure TK1013FDC.SetBusy;
begin
  FMSR := FMSR or BSY_FLAG;
end;

procedure TK1013FDC.SetNotBusy;
begin
  FMSR := FMSR and not BSY_FLAG;
end;

procedure TK1013FDC.ExecSpecify;
begin
  { Step rate and head load/unload parameters are acknowledged but not
    emulated; timing is instantaneous in the simulator }
end;

procedure TK1013FDC.ExecSenseDrive;
var
  Drive : Byte;
begin
  Drive := FCommand.Cmd[1] and CMD1_DRIVE_NUMBER_MASK;
  FCommand.Cmd[0] := FImd.GetStatus(Drive);
end;

procedure TK1013FDC.SeekImpl(IsRecalibrate: Boolean);
var
  Drive  : Byte;
  Head   : Byte;
  Cyl    : Byte;
  ResCyl : Byte;
begin
  Drive := FCommand.Cmd[1] and CMD1_DRIVE_NUMBER_MASK;
  Head  := 0;
  Cyl   := 0;
  if not IsRecalibrate then
    Cyl := FCommand.Cmd[2];

  if IsDriveMounted(Drive) then
  begin
    ResCyl := FImd.SeekTrack(Drive, Head, Cyl);

    if ResCyl <> Cyl then
      FInterruptResult[0] := ST0_ABNORMAL_TERM or ST0_SEEK_END or ST0_EC
    else
    begin
      FInterruptResult[0] := ST0_NORMAL_TERM or ST0_SEEK_END;
      { ST3_T0 must be set when the head successfully reaches cylinder 0 }
      if Cyl = 0 then
        FImd.SetDriveStatusBit(Drive, ST3_T0);
    end;

    FInterruptResult[0] := FInterruptResult[0] or (Head shl 2) or Drive;
    FInterruptResult[1] := ResCyl;
  end
  else
  begin
    FInterruptResult[0] := ST0_ABNORMAL_TERM or ST0_EC;
    FInterruptResult[1] := 0;
  end;

  FInterrupt := FInterrupt or $01;
end;

procedure TK1013FDC.ExecSeek;
begin
  SeekImpl(False);
end;

procedure TK1013FDC.ExecRecalibrate;
begin
  SeekImpl(True);
end;

procedure TK1013FDC.ExecSenseInt;
begin
  ClearInterrupt($01);
  FCommand.Cmd[0] := FInterruptResult[0];
  FCommand.Cmd[1] := FInterruptResult[1];
end;

procedure TK1013FDC.ExecReadID;
var
  Drive : Byte;
  MFM   : Boolean;
begin
  Drive := FCommand.Cmd[1] and CMD1_DRIVE_NUMBER_MASK;
  MFM   := (FCommand.Cmd[0] and CMD_MF_FLAG) <> 0;

  if not IsDriveMounted(Drive) then
  begin
    SetST0DriveError;
    Exit;
  end;

  FImd.ReadID(Drive, MFM, FCommand.Cmd);
end;

procedure TK1013FDC.ExecSectorOp;
{
  Unified handler for CMD_READ, CMD_READ_DEL, CMD_WRITE, CMD_WRITE_DEL.
}
var
  Drive, Head, Track, Sector, NBytes, EOT, DTL : Byte;
  MT, MFM, SK : Boolean;
  Mode        : UIMD.TDataMode;
  DMAAddr     : Word;
  MaxDMASize  : Word;
  Opcode      : Byte;
  IsWrite     : Boolean;
  IsDelete    : Boolean;
  DoCopy      : Boolean;
begin
  Opcode   := FCommand.Cmd[0] and CMD_MASK;
  IsWrite  := (Opcode = CMD_WRITE)    or (Opcode = CMD_WRITE_DEL);
  IsDelete := (Opcode = CMD_READ_DEL) or (Opcode = CMD_WRITE_DEL);

  MT     := (FCommand.Cmd[0] and CMD_MT_FLAG) <> 0;
  MFM    := (FCommand.Cmd[0] and CMD_MF_FLAG) <> 0;
  SK     := (not IsWrite) and ((FCommand.Cmd[0] and CMD_SK_FLAG) <> 0);
  Drive  := FCommand.Cmd[1] and CMD1_DRIVE_NUMBER_MASK;
  Track  := FCommand.Cmd[2];
  Head   := FCommand.Cmd[3];
  Sector := FCommand.Cmd[4];
  NBytes := FCommand.Cmd[5];
  EOT    := FCommand.Cmd[6];
  DTL    := FCommand.Cmd[8];

  InitDataResult(Head, Drive, Track, Sector, NBytes);

  if IsDelete then Mode := dmDeleted else Mode := dmNormal;

  if not IsDriveMounted(Drive) then
  begin
    SetST0DriveError;
    Exit;
  end;

  DMAAddr := GetDMAAddress;

  if DMAAddr = 0 then
  begin
    SetST0DMAError;
    Exit;
  end;

  MaxDMASize  := CalcMaxDMASize(DMAAddr);

  if IsWrite then
    DoCopy := (FHSR and FDC_DMADIR_FLAG) = 0
  else
    DoCopy := (FHSR and FDC_DMADIR_FLAG) <> 0;

  if IsWrite then
    FImd.WriteData(Drive, FBuffer, 0, MT, MFM, False,
                   Head, Track, Sector, NBytes, EOT, DTL, Mode, FCommand.Cmd,
                   MaxDMASize, DoCopy, @FMemory[DMAAddr])
  else
    FImd.ReadData(Drive, FBuffer, 0, MT, MFM, SK,
                  Head, Track, Sector, NBytes, EOT, DTL, Mode, FCommand.Cmd,
                  MaxDMASize, DoCopy, @FMemory[DMAAddr]);
end;

procedure TK1013FDC.ExecFormatTrack;
var
  Drive, Head, NBytes, NSect, Filler : Byte;
  MFM        : Boolean;
  DMAAddr    : Word;
  MaxDMASize : Word;
  DoCopy     : Boolean;
begin
  MFM    := (FCommand.Cmd[0] and CMD_MF_FLAG) <> 0;
  Drive  := FCommand.Cmd[1] and CMD1_DRIVE_NUMBER_MASK;
  Head   := (FCommand.Cmd[1] and CMD1_HEAD_MASK) shr CMD1_HEAD_FLAG_POS;
  NBytes := FCommand.Cmd[2];
  NSect  := FCommand.Cmd[3];
  Filler := FCommand.Cmd[5];

  if not IsDriveMounted(Drive) then
  begin
    SetST0DriveError;
    Exit;
  end;

  DMAAddr := GetDMAAddress;
  if DMAAddr = 0 then
  begin
    SetST0DMAError;
    Exit;
  end;

  InitDataResult(Head, Drive, 0, 0, 0);

  MaxDMASize := CalcMaxDMASize(DMAAddr);
  DoCopy     := (FHSR and FDC_DMADIR_FLAG) = 0;  { 0 = RAM -> disk }

  FImd.FormatTrack(Drive, FBuffer, MFM, Head, NSect, NBytes, Filler, FCommand.Cmd,
                   MaxDMASize, DoCopy, @FMemory[DMAAddr]);
end;

procedure TK1013FDC.ExecExtDir;
begin
  FImd.InitDirListing;
  FCommand.Cmd[0] := ST4_NORMAL_TERM;
end;

procedure TK1013FDC.ExecExtNxt;
var
  FileName : string;
begin
  if FImd.NextDirEntry(FileName) then
  begin
    if FExtDMAAddr <> 0 then
      WriteStringToMem(FMemory, FExtDMAAddr, FileName);
    FCommand.Cmd[0] := ST4_NORMAL_TERM;
  end
  else
    FCommand.Cmd[0] := ST4_NO_DATA;
end;

procedure TK1013FDC.ExecExtMountStart;
begin
  FMountIndex     := 0;
  FCommand.Cmd[0] := ST4_NORMAL_TERM;
end;

procedure TK1013FDC.ExecExtNextMount;
var
  FileName : string;
begin
  if FMountIndex >= MAX_DRIVES then
  begin
    FCommand.Cmd[0] := ST4_NORMAL_TERM or ST4_NO_DATA;
    Exit;
  end;

  if FExtDMAAddr <> 0 then
  begin
    FMemory[FExtDMAAddr] := FMountIndex;
    if FImd.IsMounted(FMountIndex) then
    begin
      FMemory[FExtDMAAddr + 1] := Byte(Ord(FImd.IsReadOnly(FMountIndex)));
      FileName := FImd.GetImageName(FMountIndex);
      WriteStringToMem(FMemory, FExtDMAAddr + 2, FileName);
    end
    else
    begin
      FMemory[FExtDMAAddr + 1] := 0;
      FMemory[FExtDMAAddr + 2] := 0;
    end;
  end;

  Inc(FMountIndex);
  FCommand.Cmd[0] := ST4_NORMAL_TERM;
end;

procedure TK1013FDC.ExecExtMount;
var
  Drive    : Byte;
  RoByte   : Byte;
  FileName : string;
begin
  Drive := FCommand.Cmd[1] and EXT_DRIVE_MASK;

  if FExtDMAAddr <> 0 then
  begin
    RoByte   := FMemory[FExtDMAAddr + 1];
    FileName := ReadStringFromMem(FMemory, FExtDMAAddr + 2);
    if not FImd.Mount(Drive, FileName, RoByte <> 0, FCommand.Cmd) then
      Exit;  { FCommand.Cmd already holds the error code set by Mount() }
  end;
  FCommand.Cmd[0] := ST4_NORMAL_TERM;
end;

procedure TK1013FDC.ExecExtUnmount;
var
  Drive : Byte;
begin
  Drive := FCommand.Cmd[1] and EXT_DRIVE_MASK;
  if not FImd.Unmount(Drive) then
  begin
    FCommand.Cmd[0] := ST4_ABNORMAL_TERM;
    FCommand.Cmd[1] := ST5_DRV_NOT_MOUNTED;
    Exit;
  end;
  FCommand.Cmd[0] := ST4_NORMAL_TERM;
end;

procedure TK1013FDC.ExecExtNew;
var
  Tracks, Spt, Ssize, Heads, Filler : Byte;
  IsPacked : Boolean;
  FileName : string;
begin
  if FExtDMAAddr <> 0 then
  begin
    Tracks   := FMemory[FExtDMAAddr];
    Spt      := FMemory[FExtDMAAddr + 1];
    Ssize    := FMemory[FExtDMAAddr + 2] and $07;
    IsPacked := (FMemory[FExtDMAAddr + 2] and $80) <> 0;
    if (FMemory[FExtDMAAddr + 2] and $40) <> 0 then Heads := 2
    else                                              Heads := 1;
    Filler   := FMemory[FExtDMAAddr + 3];
    FileName := ReadStringFromMem(FMemory, FExtDMAAddr + 4);
    if not FImd.NewImage(FileName, Heads, Tracks, Spt, Ssize, Filler, IsPacked, FCommand.Cmd) then
      Exit;
  end;
  FCommand.Cmd[0] := ST4_NORMAL_TERM;
end;

procedure TK1013FDC.ExecExtErase;
var
  FileName : string;
begin
  FileName := ReadStringFromMem(FMemory, FExtDMAAddr);
  if not FImd.ImageErase(FileName, FCommand.Cmd) then
    Exit;  { FCommand.Cmd already holds the error code set by ImageErase() }
  FCommand.Cmd[0] := ST4_NORMAL_TERM;
end;

procedure TK1013FDC.ExecExtCopy;
{ NeedDMA = True }
var
  FileName, FileName2 : string;
begin
  ReadStringPair(FExtDMAAddr, FileName, FileName2);
  if not FImd.ImageCopy(FileName, FileName2, False, FCommand.Cmd) then
    Exit;  { FCommand.Cmd already holds the error code set by ImageCopy() }
  FCommand.Cmd[0] := ST4_NORMAL_TERM;
end;

procedure TK1013FDC.ExecExtMove;
var
  FileName, FileName2 : string;
begin
  ReadStringPair(FExtDMAAddr, FileName, FileName2);
  if not FImd.ImageRename(FileName, FileName2, FCommand.Cmd) then
    Exit;  { FCommand.Cmd already holds the error code set by ImageRename() }
  FCommand.Cmd[0] := ST4_NORMAL_TERM;
end;

procedure TK1013FDC.ExecExtSave;
begin
  FImd.SaveConfig;
  FCommand.Cmd[0] := ST4_NORMAL_TERM;
end;

procedure TK1013FDC.ExecExtended;
var
  SubCmd : Byte;
  Idx    : Integer;
begin
  SubCmd      := FCommand.Cmd[1] and EXT_CMD_MASK;
  FExtDMAAddr := GetDMAAddress;

  Idx := FindExtCommand(SubCmd);

  if Idx < 0 then
    FCommand.Cmd[0] := ST4_INVALID_CMD
  else if FExtCommandTable[Idx].NeedDMA and (FExtDMAAddr = 0) then
  begin
    FCommand.Cmd[0] := ST4_BAD_PARAM;
    FCommand.Cmd[1] := 0;
  end
  else
    FExtCommandTable[Idx].Exec;

  FCommand.ResLen := EXT_RES_LEN;
  FCommand.ResPos := 0;
  FMSR            := FMSR or DIR_FLAG;
  FInterrupt      := FInterrupt or $02;
  RaiseInterrupt;
  FState          := fdcStatus;
end;

procedure TK1013FDC.BuildCommandTable;

  procedure AddCmd(Idx: Integer; AOp, ACmd, ARes: Byte;
                   AExec: TCommandProc; APost: TPostAction);
  begin
    FCommandTable[Idx].Opcode := AOp;
    FCommandTable[Idx].CmdLen := ACmd;
    FCommandTable[Idx].ResLen := ARes;
    FCommandTable[Idx].Exec   := AExec;
    FCommandTable[Idx].Post   := APost;
  end;

begin
  AddCmd( 0, CMD_SPECIFY,     SPECIFY_CMD_LEN,     SPECIFY_RES_LEN,     @ExecSpecify,     paIdle);
  AddCmd( 1, CMD_SENSE_DRIVE, SENSE_DRIVE_CMD_LEN, SENSE_DRIVE_RES_LEN, @ExecSenseDrive,  paStatus);
  AddCmd( 2, CMD_READ,        READ_CMD_LEN,        READ_RES_LEN,        @ExecSectorOp,    paStatusIRQ);
  AddCmd( 3, CMD_READ_DEL,    READ_CMD_LEN,        READ_RES_LEN,        @ExecSectorOp,    paStatusIRQ);
  AddCmd( 4, CMD_WRITE,       READ_CMD_LEN,        READ_RES_LEN,        @ExecSectorOp,    paStatusIRQ);
  AddCmd( 5, CMD_WRITE_DEL,   READ_CMD_LEN,        READ_RES_LEN,        @ExecSectorOp,    paStatusIRQ);
  AddCmd( 6, CMD_RECALIBRATE, RECALIBRATE_CMD_LEN, RECALIBRATE_RES_LEN, @ExecRecalibrate, paIdleIRQ);
  AddCmd( 7, CMD_SENSE_INT,   SENSE_INT_CMD_LEN,   SENSE_INT_RES_LEN,   @ExecSenseInt,    paStatus);
  AddCmd( 8, CMD_READ_ID,     READ_ID_CMD_LEN,     READ_ID_RES_LEN,     @ExecReadID,      paStatus);
  AddCmd( 9, CMD_FORMAT,      FORMAT_CMD_LEN,      FORMAT_RES_LEN,      @ExecFormatTrack, paStatusIRQ);
  AddCmd(10, CMD_SEEK,        SEEK_CMD_LEN,        SEEK_RES_LEN,        @ExecSeek,        paIdleIRQ);
  AddCmd(11, CMD_EXTENDED,    EXT_CMD_LEN,         EXT_RES_LEN,         @ExecExtended,    paHandled);
end;

procedure TK1013FDC.BuildExtCommandTable;

  procedure AddExt(Idx: Integer; ASubCmd: Byte;
                   ANeedDMA: Boolean; AExec: TCommandProc);
  begin
    FExtCommandTable[Idx].SubCmd  := ASubCmd;
    FExtCommandTable[Idx].NeedDMA := ANeedDMA;
    FExtCommandTable[Idx].Exec    := AExec;
  end;

begin
  AddExt( 0, EXT_CMD_DIR,     False, @ExecExtDir);
  AddExt( 1, EXT_CMD_NXT,     False, @ExecExtNxt);
  AddExt( 2, EXT_CMD_MNTS,    False, @ExecExtMountStart);
  AddExt( 3, EXT_CMD_NXT_MNT, False, @ExecExtNextMount);
  AddExt( 4, EXT_CMD_MNT,     True,  @ExecExtMount);
  AddExt( 5, EXT_CMD_UMNT,    False, @ExecExtUnmount);
  AddExt( 6, EXT_CMD_NEW,     True,  @ExecExtNew);
  AddExt( 7, EXT_CMD_ERA,     True,  @ExecExtErase);
  AddExt( 8, EXT_CMD_CPY,     True,  @ExecExtCopy);
  AddExt( 9, EXT_CMD_MOV,     True,  @ExecExtMove);
  AddExt(10, EXT_CMD_SAV,     False, @ExecExtSave);
end;

function TK1013FDC.FindCommand(Opcode: Byte): Integer;
var
  i : Integer;
begin
  for i := 0 to High(FCommandTable) do
    if FCommandTable[i].Opcode = Opcode then
      Exit(i);
  Result := -1;
end;

function TK1013FDC.FindExtCommand(SubCmd: Byte): Integer;
var
  i : Integer;
begin
  for i := 0 to High(FExtCommandTable) do
    if FExtCommandTable[i].SubCmd = SubCmd then
      Exit(i);
  Result := -1;
end;

procedure TK1013FDC.ApplyPostAction(Post: TPostAction; ResLen: Byte);
begin
  case Post of
    paIdle:
      begin
        { Direct assignment resets FMSR to exactly RQM_FLAG, intentionally
          clearing DIR, BSY, and any drive-busy bits. This matches the
          fully-idle state after SPECIFY. Use SetReady/SetNotBusy instead if
          only those two bits should be touched. }
        FState := fdcIdle;
        FMSR   := RQM_FLAG;
      end;
    paIdleIRQ:
      begin
        FState := fdcIdle;
        SetReady;     { RQM first, matching fdc.c order }
        SetNotBusy;
        RaiseInterrupt;
      end;
    paStatus:
      begin
        FState          := fdcStatus;
        FCommand.ResLen := ResLen;
        FCommand.ResPos := 0;
        FMSR            := FMSR or DIR_FLAG;
      end;
    paStatusIRQ:
      begin
        FState          := fdcStatus;
        FCommand.ResLen := ResLen;
        FCommand.ResPos := 0;
        FMSR            := FMSR or DIR_FLAG;
        SetReady;     { RQM after DIR, matching fdc.c order }
        FInterrupt := FInterrupt or $02;
        RaiseInterrupt;
      end;
    paHandled:
      ;  { ExecExtended manages all state transitions internally }
  end;
end;

procedure TK1013FDC.ExecuteCommand;
var
  Idx : Integer;
begin
  Idx := FindCommand(FCommand.Cmd[0] and CMD_MASK);

  if Idx < 0 then
  begin
    { Unknown opcode: return ST0_INVALID_CMD ($80) in a 1-byte status phase }
    FCommand.Cmd[0] := ST0_INVALID_CMD;
    FCommand.ResLen := 1;
    FCommand.ResPos := 0;
    FMSR            := FMSR or DIR_FLAG;
    FState          := fdcStatus;
    Exit;
  end;

  FCommandTable[Idx].Exec;
  ApplyPostAction(FCommandTable[Idx].Post, FCommandTable[Idx].ResLen);
end;

procedure TK1013FDC.GetNextCommandByte;
begin
  FUDR := FLastUDR;
  FCommand.Cmd[FCommand.CmdPos] := FUDR;
  Inc(FCommand.CmdPos);
  if FCommand.CmdPos >= FCommand.CmdLen then
    ExecuteCommand;
end;

procedure TK1013FDC.GetNextResultByte;
begin
  Inc(FCommand.ResPos);
  if FCommand.ResPos >= FCommand.ResLen then
  begin
    FState := fdcIdle;
    FMSR   := FMSR and not DIR_FLAG;
    ClearInterrupt($02);
  end;
end;

procedure TK1013FDC.RaiseInterrupt;
{
  The K-1013 uses active-low logic for the IRQ request line:
    FDC_IRQREQ_FLAG clear (0) = interrupt pending
    FDC_IRQREQ_FLAG set   (1) = no interrupt
}
begin
  if FInterrupt <> 0 then
    FHSR := FHSR and not FDC_IRQREQ_FLAG
  else
    FHSR := FHSR or FDC_IRQREQ_FLAG;
end;

procedure TK1013FDC.ClearInterrupt(IntMask: Byte);
begin
  FInterrupt := FInterrupt and not IntMask;
  RaiseInterrupt;
end;

procedure TK1013FDC.HandleUDRRead;
begin
  if FState = fdcStatus then
  begin
    ClearInterrupt($02);
    SetReady;
    if FCommand.ResPos >= FCommand.ResLen - 1 then
      SetNotBusy;
    FUDR     := FCommand.Cmd[FCommand.ResPos];
    FLastUDR := FUDR;
    GetNextResultByte;
  end
  else if FState = fdcCommand then
  begin
    { Reading UDR during the command phase is unexpected; this path acts as a
      defensive fallback in case the host reads before all bytes are sent. }
    if FCommand.CmdPos >= FCommand.CmdLen then
      ExecuteCommand;
  end;
end;

procedure TK1013FDC.HandleUDRWrite(Value: Byte);
var
  Idx     : Integer;
  ExtIdx  : Integer;
begin
  if FState = fdcIdle then
  begin
    FUDR            := Value;
    FLastUDR        := Value;
    FCommand.Cmd[0] := FUDR;
    FCommand.CmdPos := 1;

    Idx := FindCommand(FUDR and CMD_MASK);
    if Idx >= 0 then
    begin
      FCommand.CmdLen := FCommandTable[Idx].CmdLen;
      FCommand.ResLen := FCommandTable[Idx].ResLen;

      if FCommandTable[Idx].Opcode = CMD_EXTENDED then
        ExtIdx := FindExtCommand(FUDR and EXT_CMD_MASK);
    end
    else
    begin
      FCommand.CmdLen := 1;
      FCommand.ResLen := 0;
    end;

    FState := fdcCommand;
    SetBusy;

    if FCommand.CmdPos >= FCommand.CmdLen then
      ExecuteCommand;
  end
  else if FState = fdcCommand then
  begin
    FLastUDR := Value;
    FCommand.Cmd[FCommand.CmdPos] := Value;
    GetNextCommandByte;
  end;
end;

function TK1013FDC.ReadRegister(Offset: Word): Byte;
begin
  Result := 0;
  case Offset and $07 of
    0:
      begin
        if FOptionSwitch then
          FHSR := FHSR or FDC_OPTSWT_FLAG
        else
          FHSR := FHSR and not FDC_OPTSWT_FLAG;
        Result := FHSR;
      end;
    2: Result := FDAR;
    4: Result := FDBR;
    6: Result := FMSR;
    7:
      begin
        HandleUDRRead;
        Result := FUDR;
      end;
  end;
end;

procedure TK1013FDC.WriteRegister(Offset: Word; Value: Byte);
begin
  case Offset and $07 of
    0: FHSR := (FHSR and $C0) or (Value and $3F);
    2: FDAR := Value;
    4: FDBR := Value;
    7: HandleUDRWrite(Value);
  end;
end;

procedure TK1013FDC.SetEnabled(AEnabled: Boolean);
begin
  FEnabled := AEnabled;
end;

function TK1013FDC.IsEnabled: Boolean;
begin
  Result := FEnabled;
end;

procedure TK1013FDC.SetOptionSwitch(AEnabled: Boolean);
begin
  FOptionSwitch := AEnabled;
end;

function TK1013FDC.GetOptionSwitch: Boolean;
begin
  Result := FOptionSwitch;
end;

procedure TK1013FDC.SetUserBlock(Addr: Word);
begin
  FUserBlock := Addr;
end;

function TK1013FDC.GetUserBlock: Word;
begin
  Result := FUserBlock;
end;

procedure TK1013FDC.SetSystemBlock(Addr: Word);
begin
  FSystemBlock := Addr;
end;

function TK1013FDC.GetSystemBlock: Word;
begin
  Result := FSystemBlock;
end;

procedure TK1013FDC.SetMemoryPointer(Mem: PByte);
begin
  FMemory := Mem;
end;

procedure TK1013FDC.SetImdController(Imd: TObject);
begin
  FImd := TImdController(Imd);
end;

function TK1013FDC.GetImdController: TObject;
begin
  Result := FImd;
end;

function TK1013FDC.GetLastUDR: Byte;
begin
  Result := FLastUDR;
end;

function TK1013FDC.GetInternalHSR: Byte;
begin
  Result := FHSR;
end;

function TK1013FDC.GetInternalMSR: Byte;
begin
  Result := FMSR;
end;

end.
