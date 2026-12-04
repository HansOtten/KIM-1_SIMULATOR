unit uSDShield;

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
  Classes, SysUtils, usdcard;

type
  TShieldState = (
    stIdle,
    stReceivingPar,
    stSending
  );

  TCommandEntry = record
    CmdCode: Byte;
    FixedBytes: Integer;
    StringCount: Integer;
    CommandHandler: procedure of object;
  end;

  TSDShield = class
  private
    FEnabled: Boolean;
    FState: TShieldState;
    FAck: Boolean;
    FDataBuffer: array[0..266] of Byte;
    FBufferPos: Integer;
    FBytesReceived: Integer;
    FBytesExpected: Integer;
    FStringsReceived: Integer;
    FStringsExpected: Integer;
    FResponseBuffer: array[0..266] of Byte;
    FResponsePos: Integer;
    FResponseIndex: Integer;
    FResponsePending: Boolean;
    FDiskImagesDir: string;
    FCommandIndex: Integer;
    FEntry: TCommandEntry;
    FDirEnd: Boolean;
    FPORTB: Byte;

    class var FCommandTable: array of TCommandEntry;
    procedure InitializeCommandTable;

    function FindCommand(Cmd: Byte): Integer;
    function GetCommandEntry: TCommandEntry;
    function ExtractString(StartPos: Integer): string;
    function ExtractFirstString: string;
    function ExtractSecondString: string;

    procedure InitResponse;
    procedure CommitResponse;
    procedure ClearResponse;
    procedure AppendByteToResponse(Value: Byte);
    procedure SendAck;
    procedure SendNak(ErrorCode: Byte);
    procedure SendVersion(Major, Minor: Byte);
    procedure SendPong;
    procedure SendStatus(Drive: Byte);
    procedure SendSectorData(const Data: array of Byte);
    procedure SendEndOfDir;

    procedure ResetForNewCommand;
    procedure GetParameter;
    procedure AdvanceResponse;

    procedure DoGetVersion;
    procedure DoPing;
    procedure DoGetDir;
    procedure DoGetMounted;
    procedure DoMount;
    procedure DoUnmount;
    procedure DoGetStatus;
    procedure DoReadSector;
    procedure DoWriteSector;
    procedure DoSaveConfig;
    procedure DoFormat;
    procedure DoErase;
    procedure DoRename;
    procedure DoCopy;
    procedure DoProtoVersion;
    procedure DoGetClock;
    procedure DoSetClock;
    procedure DoGetMax;
    procedure DoReadFile;
    procedure DoReadBytes;
    procedure DoWriteFile;
    procedure DoWriteBytes;
    procedure DoDone;

    procedure HandleDirOut(Data: Byte);
    procedure HandleDirIn(Data: Byte);
    procedure HandleIdleState(NewStrobe: Boolean);
    procedure HandleReceivingParState(NewStrobe: Boolean);

  public
    FDisks: TDisks;

    constructor Create;
    destructor Destroy; override;

    procedure SetEnabled(AEnabled: Boolean);
    function IsEnabled: Boolean;
    procedure SetDiskImagesDir(ADir: string);

    function ReceiveData(Data: Byte): Byte;
    function SendData: Byte;
    function ReadControl(Data: Byte): Byte;
    function SendControl: Byte;
  end;

var
  SDShield: TSDShield;

implementation

const
{$I pario.inc}

{ TSDShield }

procedure TSDShield.InitializeCommandTable;
begin
  SetLength(FCommandTable, 23);

  FCommandTable[0].CmdCode        := CMD_GET_VERSION;
  FCommandTable[0].FixedBytes     := 0;
  FCommandTable[0].StringCount    := 0;
  FCommandTable[0].CommandHandler := @DoGetVersion;

  FCommandTable[1].CmdCode        := CMD_PING;
  FCommandTable[1].FixedBytes     := 0;
  FCommandTable[1].StringCount    := 0;
  FCommandTable[1].CommandHandler := @DoPing;

  FCommandTable[2].CmdCode        := CMD_GET_DIR;
  FCommandTable[2].FixedBytes     := 0;
  FCommandTable[2].StringCount    := 0;
  FCommandTable[2].CommandHandler := @DoGetDir;

  FCommandTable[3].CmdCode        := CMD_GET_MOUNTED;
  FCommandTable[3].FixedBytes     := 0;
  FCommandTable[3].StringCount    := 0;
  FCommandTable[3].CommandHandler := @DoGetMounted;

  FCommandTable[4].CmdCode        := CMD_MOUNT;
  FCommandTable[4].FixedBytes     := 2;
  FCommandTable[4].StringCount    := 1;
  FCommandTable[4].CommandHandler := @DoMount;

  FCommandTable[5].CmdCode        := CMD_UNMOUNT;
  FCommandTable[5].FixedBytes     := 1;
  FCommandTable[5].StringCount    := 0;
  FCommandTable[5].CommandHandler := @DoUnmount;

  FCommandTable[6].CmdCode        := CMD_GET_STATUS;
  FCommandTable[6].FixedBytes     := 1;
  FCommandTable[6].StringCount    := 0;
  FCommandTable[6].CommandHandler := @DoGetStatus;

  FCommandTable[7].CmdCode        := CMD_READ_SECTOR;
  FCommandTable[7].FixedBytes     := 5;
  FCommandTable[7].StringCount    := 0;
  FCommandTable[7].CommandHandler := @DoReadSector;

  FCommandTable[8].CmdCode        := CMD_WRITE_SECTOR;
  FCommandTable[8].FixedBytes     := 261;
  FCommandTable[8].StringCount    := 0;
  FCommandTable[8].CommandHandler := @DoWriteSector;

  FCommandTable[9].CmdCode        := CMD_SAVE_CONFIG;
  FCommandTable[9].FixedBytes     := 0;
  FCommandTable[9].StringCount    := 0;
  FCommandTable[9].CommandHandler := @DoSaveConfig;

  FCommandTable[10].CmdCode        := CMD_FORMAT;
  FCommandTable[10].FixedBytes     := 3;
  FCommandTable[10].StringCount    := 1;
  FCommandTable[10].CommandHandler := @DoFormat;

  FCommandTable[11].CmdCode        := CMD_ERASE;
  FCommandTable[11].FixedBytes     := 0;
  FCommandTable[11].StringCount    := 1;
  FCommandTable[11].CommandHandler := @DoErase;

  FCommandTable[12].CmdCode        := CMD_RENAME;
  FCommandTable[12].FixedBytes     := 0;
  FCommandTable[12].StringCount    := 2;
  FCommandTable[12].CommandHandler := @DoRename;

  FCommandTable[13].CmdCode        := CMD_COPY;
  FCommandTable[13].FixedBytes     := 0;
  FCommandTable[13].StringCount    := 2;
  FCommandTable[13].CommandHandler := @DoCopy;

  FCommandTable[14].CmdCode        := CMD_PROTO_VERSION;
  FCommandTable[14].FixedBytes     := 0;
  FCommandTable[14].StringCount    := 0;
  FCommandTable[14].CommandHandler := @DoProtoVersion;

  FCommandTable[15].CmdCode        := CMD_GET_CLOCK;
  FCommandTable[15].FixedBytes     := 0;
  FCommandTable[15].StringCount    := 0;
  FCommandTable[15].CommandHandler := @DoGetClock;

  FCommandTable[16].CmdCode        := CMD_SET_CLOCK;
  FCommandTable[16].FixedBytes     := 8;
  FCommandTable[16].StringCount    := 0;
  FCommandTable[16].CommandHandler := @DoSetClock;

  FCommandTable[17].CmdCode        := CMD_GET_MAX;
  FCommandTable[17].FixedBytes     := 0;
  FCommandTable[17].StringCount    := 0;
  FCommandTable[17].CommandHandler := @DoGetMax;

  FCommandTable[18].CmdCode        := CMD_READ_FILE;
  FCommandTable[18].FixedBytes     := 0;
  FCommandTable[18].StringCount    := 1;
  FCommandTable[18].CommandHandler := @DoReadFile;

  FCommandTable[19].CmdCode        := CMD_WRITE_FILE;
  FCommandTable[19].FixedBytes     := 0;
  FCommandTable[19].StringCount    := 1;
  FCommandTable[19].CommandHandler := @DoWriteFile;

  FCommandTable[20].CmdCode        := CMD_READ_BYTES;
  FCommandTable[20].FixedBytes     := 1;
  FCommandTable[20].StringCount    := 0;
  FCommandTable[20].CommandHandler := @DoReadBytes;

  FCommandTable[21].CmdCode        := CMD_WRITE_BYTES;
  FCommandTable[21].FixedBytes     := 1;
  FCommandTable[21].StringCount    := 0;
  FCommandTable[21].CommandHandler := @DoWriteBytes;

  FCommandTable[22].CmdCode        := CMD_DONE;
  FCommandTable[22].FixedBytes     := 0;
  FCommandTable[22].StringCount    := 0;
  FCommandTable[22].CommandHandler := @DoDone;
end;

constructor TSDShield.Create;
begin
  inherited Create;
  if Length(FCommandTable) = 0 then
    InitializeCommandTable;
  FEnabled       := False;
  FDisks         := TDisks.Create;
  FDiskImagesDir := '';
  FPORTB         := 0;
end;

destructor TSDShield.Destroy;
begin
  FDisks.Free;
  inherited Destroy;
end;

procedure TSDShield.SetEnabled(AEnabled: Boolean);
begin
  FEnabled := AEnabled;

  if AEnabled then
  begin
    FState           := stIdle;
    FBufferPos       := 0;
    FBytesExpected   := 0;
    FBytesReceived   := 0;
    FStringsReceived := 0;
    FStringsExpected := 0;
    FResponsePos     := 0;
    FResponseIndex   := 0;
    FResponsePending := False;
    FAck             := False;
    FDisks.ResetDirListing;
    FDirEnd          := False;
    if FDiskImagesDir <> '' then
      FDisks.SetDiskImagesDir(FDiskImagesDir);
  end
  else
    FDisks.EndDirListing;
end;

function TSDShield.IsEnabled: Boolean;
begin
  Result := FEnabled;
end;

procedure TSDShield.SetDiskImagesDir(ADir: string);
begin
  FDisks.EndDirListing;
  FDiskImagesDir := ADir;
  if FEnabled and (ADir <> '') then
    FDisks.SetDiskImagesDir(ADir);
end;

function TSDShield.FindCommand(Cmd: Byte): Integer;
var
  i: Integer;
begin
  Result := -1;
  for i := Low(FCommandTable) to High(FCommandTable) do
    if FCommandTable[i].CmdCode = Cmd then
    begin
      Result := i;
      Exit;
    end;
end;

function TSDShield.GetCommandEntry: TCommandEntry;
begin
  if (FCommandIndex >= 0) and (FCommandIndex <= High(FCommandTable)) then
    Result := FCommandTable[FCommandIndex]
  else
    FillChar(Result, SizeOf(Result), 0);
end;

function TSDShield.ExtractString(StartPos: Integer): string;
var
  i, Len: Integer;
begin
  Result := '';
  if StartPos >= FBufferPos then
    Exit;

  Len := 0;
  while (StartPos + Len < FBufferPos) and (FDataBuffer[StartPos + Len] <> 0) do
    Inc(Len);

  SetLength(Result, Len);
  for i := 0 to Len - 1 do
    Result[i + 1] := Chr(FDataBuffer[StartPos + i]);
end;

function TSDShield.ExtractFirstString: string;
begin
  Result := ExtractString(1);
end;

function TSDShield.ExtractSecondString: string;
{ Skips the first null-terminated string, then extracts the second one }
var
  i: Integer;
begin
  i := 1;
  while (i < FBufferPos) and (FDataBuffer[i] <> 0) do
    Inc(i);
  Inc(i); { Step past the null terminator }
  Result := ExtractString(i);
end;

procedure TSDShield.InitResponse;
begin
  FResponsePos := 0;
end;

procedure TSDShield.CommitResponse;
begin
  FResponseIndex   := 0;
  FResponsePending := True;
end;

procedure TSDShield.ClearResponse;
begin
  FResponsePending := False;
  FResponsePos     := 0;
  FResponseIndex   := 0;
  FBufferPos       := 0;
end;

procedure TSDShield.AppendByteToResponse(Value: Byte);
{ Appends a single byte to the response buffer with bounds protection }
begin
  if FResponsePos <= High(FResponseBuffer) then
  begin
    FResponseBuffer[FResponsePos] := Value;
    Inc(FResponsePos);
  end;
end;

procedure TSDShield.SendAck;
begin
  InitResponse;
  FResponseBuffer[0] := RESP_ACK;
  FResponsePos       := 1;
  CommitResponse;
end;

procedure TSDShield.SendNak(ErrorCode: Byte);
begin
  InitResponse;
  FResponseBuffer[0] := RESP_NAK;
  FResponseBuffer[1] := ErrorCode;
  FResponsePos       := 2;
  CommitResponse;
end;

procedure TSDShield.SendVersion(Major, Minor: Byte);
begin
  InitResponse;
  FResponseBuffer[0] := RESP_VERSION;
  FResponseBuffer[1] := Major;
  FResponseBuffer[2] := Minor;
  FResponsePos       := 3;
  CommitResponse;
end;

procedure TSDShield.SendPong;
begin
  InitResponse;
  FResponseBuffer[0] := RESP_PONG;
  FResponsePos       := 1;
  CommitResponse;
end;

procedure TSDShield.SendStatus(Drive: Byte);
begin
  InitResponse;
  FResponseBuffer[0] := RESP_STATUS;
  FResponseBuffer[1] := FDisks.GetStatus(Drive);
  FResponsePos       := 2;
  CommitResponse;
end;

procedure TSDShield.SendSectorData(const Data: array of Byte);
var
  i: Integer;
begin
  InitResponse;
  FResponseBuffer[0] := RESP_SECTOR_DATA;
  for i := 0 to 255 do
    FResponseBuffer[1 + i] := Data[i];
  FResponsePos := 257;
  CommitResponse;
end;

procedure TSDShield.SendEndOfDir;
begin
  InitResponse;
  FResponseBuffer[0] := RESP_DIR_END;
  FResponsePos       := 1;
  FDirEnd            := True;
  CommitResponse;
end;

procedure TSDShield.ResetForNewCommand;
begin
  FEntry           := GetCommandEntry;
  FBufferPos       := 1;
  FBytesReceived   := 0;
  FStringsReceived := 0;
  FBytesExpected   := FEntry.FixedBytes;
  FStringsExpected := FEntry.StringCount;
end;

procedure TSDShield.GetParameter;
{ Tracks incoming bytes and fires the command handler once all parameters
  have been received. }
var
  ByteReceived: Byte;
begin
  Inc(FBytesReceived);

  { Wait until all fixed-size parameters have arrived }
  if FBytesReceived < FBytesExpected then
    Exit;

  ByteReceived := FDataBuffer[FBufferPos - 1];

  { Get null-terminated string parameters }
  if (FStringsReceived < FStringsExpected) and (ByteReceived = 0) then
    Inc(FStringsReceived);

  if FStringsReceived >= FStringsExpected then
    FEntry.CommandHandler;
end;

procedure TSDShield.AdvanceResponse;
begin
  Inc(FResponseIndex);

  { Invoke command handler for multi-part responses }
  if FResponseIndex >= FResponsePos then
    FEntry.CommandHandler;
end;

procedure TSDShield.DoGetVersion;
begin
  if FState = stSending then
    ClearResponse
  else
    SendVersion(1, 0);
end;

procedure TSDShield.DoPing;
begin
  if FState = stSending then
    ClearResponse
  else
    SendPong;
end;

procedure TSDShield.DoGetDir;
var
  Name: string;
  NameLen, i: Integer;
begin
  { On first invocation (new command): reset dir state before any other check }
  if FState = stReceivingPar then
  begin
    FDisks.ResetDirListing;
    FDirEnd := False;
  end;

  { Called again by AdvanceResponse after SendEndOfDir was fully transmitted }
  if FDirEnd then
  begin
    ClearResponse;
    Exit;
  end;

  if FDisks.NextDirEntry(Name) then
  begin
    InitResponse;
    FResponseBuffer[0] := RESP_DIR;
    FResponsePos       := 1;

    NameLen := Length(Name);
    if NameLen > 245 then
      NameLen := 245;

    for i := 1 to NameLen do
      AppendByteToResponse(Ord(Name[i]));
    AppendByteToResponse(0);

    CommitResponse;
  end
  else
    SendEndOfDir;
end;

procedure TSDShield.DoGetMounted;
var
  i, j: Integer;
  Filename: string;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  InitResponse;
  for i := 0 to MAX_DISKS-1 do
  begin
    AppendByteToResponse(RESP_MOUNTED);
    AppendByteToResponse(i);

    if FDisks.isDriveValidPublic(i) and FDisks.isMounted(i) then
    begin
      AppendByteToResponse(Ord(FDisks.isReadOnly(i)));
      Filename := FDisks.GetFilename(i);
      for j := 1 to Length(Filename) do
        AppendByteToResponse(Ord(UpCase(Filename[j])));
      AppendByteToResponse(0);
    end
    else
    begin
      AppendByteToResponse(0); { not mounted  }
      AppendByteToResponse(0); { empty name   }
    end;
  end;
  AppendByteToResponse(RESP_DIR_END);
  CommitResponse;
end;

procedure TSDShield.DoMount;
var
  Drive: Byte;
  IsReadOnly: Boolean;
  Filename: string;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  Drive      := FDataBuffer[1];
  IsReadOnly := FDataBuffer[2] <> 0;
  Filename   := ExtractString(3);

  if Filename = '' then
  begin
    SendNak(ERR_FILE_NOT_FOUND);
    Exit;
  end;

  if FDisks.Mount(Drive, Filename, IsReadOnly) then
    SendAck
  else
    SendNak(FDisks.GetErrorCode);
end;

procedure TSDShield.DoUnmount;
var
  Drive: Byte;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  Drive := FDataBuffer[1];
  FDisks.Unmount(Drive);
  SendAck;
end;

procedure TSDShield.DoGetStatus;
var
  Drive: Byte;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  Drive := FDataBuffer[1];
  SendStatus(Drive);
end;

procedure TSDShield.DoReadSector;
var
  Drive: Byte;
  Track, Sector, SecPerTrack: Byte;
  Offset: LongWord;
  Buffer: array of Byte;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  Drive       := FDataBuffer[1];
  Track       := FDataBuffer[3];
  Sector      := FDataBuffer[4];
  SecPerTrack := FDataBuffer[5];
  Offset      := (LongWord(Track) * SecPerTrack + Sector) * 256;

  SetLength(Buffer, 256);
  if FDisks.Read(Drive, Offset, Buffer) then
    SendSectorData(Buffer)
  else
    SendNak(FDisks.GetErrorCode);
end;

procedure TSDShield.DoWriteSector;
var
  Drive: Byte;
  Track, Sector, SecPerTrack: Byte;
  Offset: LongWord;
  Buffer: array of Byte;
  i: Integer;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  Drive       := FDataBuffer[1];
  Track       := FDataBuffer[3];
  Sector      := FDataBuffer[4];
  SecPerTrack := FDataBuffer[5];
  Offset      := (LongWord(Track) * SecPerTrack + Sector) * 256;

  SetLength(Buffer, 256);
  for i := 0 to 255 do
    Buffer[i] := FDataBuffer[6 + i];

  if FDisks.Write(Drive, Offset, Buffer) then
    SendAck
  else
    SendNak(FDisks.GetErrorCode);
end;

procedure TSDShield.DoSaveConfig;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  if FDisks.SaveConfig then
    SendAck
  else
    SendNak(FDisks.GetErrorCode);
end;

procedure TSDShield.DoFormat;
var
  Track, Sector, FillPattern: Byte;
  Filename: string;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  Track       := FDataBuffer[1];
  Sector      := FDataBuffer[2];
  FillPattern := FDataBuffer[3];
  Filename    := ExtractString(4);

  if Filename = '' then
  begin
    SendNak(ERR_FILE_NOT_FOUND);
    Exit;
  end;

  if FDisks.Format(Filename, Track, Sector, FillPattern) then
    SendAck
  else
    SendNak(FDisks.GetErrorCode);
end;

procedure TSDShield.DoErase;
var
  Filename: string;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  Filename := ExtractFirstString;

  if Filename = '' then
  begin
    SendNak(ERR_FILE_NOT_FOUND);
    Exit;
  end;

  if FDisks.Erase(Filename) then
    SendAck
  else
    SendNak(FDisks.GetErrorCode);
end;

procedure TSDShield.DoRename;
var
  SourceFile, DestFile: string;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  SourceFile := ExtractFirstString;
  DestFile   := ExtractSecondString;

  if (SourceFile = '') or (DestFile = '') then
  begin
    SendNak(ERR_FILE_NOT_FOUND);
    Exit;
  end;

  if FDisks.Rename(SourceFile, DestFile) then
    SendAck
  else
    SendNak(FDisks.GetErrorCode);
end;

procedure TSDShield.DoCopy;
var
  SourceFile, DestFile: string;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  SourceFile := ExtractFirstString;
  DestFile   := ExtractSecondString;

  if (SourceFile = '') or (DestFile = '') then
  begin
    SendNak(ERR_FILE_NOT_FOUND);
    Exit;
  end;

  if FDisks.CopyFile(SourceFile, DestFile) then
    SendAck
  else
    SendNak(FDisks.GetErrorCode);
end;

procedure TSDShield.DoProtoVersion;
{ Sends only the protocol major version number (2 bytes: type + number).
  Intentionally different from SendVersion, which always includes a minor byte. }
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  InitResponse;
  FResponseBuffer[0] := RESP_VERSION;
  FResponseBuffer[1] := 2;
  FResponsePos       := 2;
  CommitResponse;
end;

procedure TSDShield.DoGetClock;
{ Sends back real time clock info in MDYYHmSd format:
    M  Month        1..12
    D  Day          1..31
    Y  Year high    always 0
    Y  Year low     years since 2000
    H  Hour         0..23
    m  Minute       0..59
    S  Second       0..59
    d  Day of week  1..7  (1 = Sunday) }
var
  T: TDateTime;
  Year, Month, Day: Word;
  Hour, Minute, Second, Millisecond: Word;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  T := Now;
  DecodeDate(T, Year, Month, Day);
  DecodeTime(T, Hour, Minute, Second, Millisecond);

  InitResponse;
  FResponseBuffer[0] := RESP_CLOCK_DATA;
  FResponseBuffer[1] := Month;
  FResponseBuffer[2] := Day;
  FResponseBuffer[3] := 0;                      { Year high byte, always 0 }
  FResponseBuffer[4] := Byte(Year - 2000);      { Year low byte, years since 2000 }
  FResponseBuffer[5] := Hour;
  FResponseBuffer[6] := Minute;
  FResponseBuffer[7] := Second;
  FResponseBuffer[8] := DayOfWeek(Now);         { 1 = Sunday .. 7 = Saturday }
  FResponsePos       := 9;
  CommitResponse;
end;

procedure TSDShield.DoSetClock;
{ NOTE: CMD_SET_CLOCK = $07 = CMD_GET_CLOCK (see pario.inc). FindCommand will
  always match DoGetClock first — this handler is currently unreachable.
  Keeping it as a stub until the protocol assigns a distinct command code. }
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  SendAck;
end;

procedure TSDShield.DoGetMax;
{ Sends back max number of disks }
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  InitResponse;
  FResponseBuffer[0] := RESP_MAX_DRIVES;
  FResponseBuffer[1] := MAX_DISKS;
  FResponsePos       := 2;
  CommitResponse;
end;

procedure TSDShield.DoReadFile;
{ Opens file for reading }
var
  Filename: string;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  Filename := ExtractFirstString;

  if not FDisks.OpenFile(Filename, False) then
    SendNak(ERR_FILE_NOT_FOUND)
  else
    SendAck;
end;

procedure TSDShield.DoWriteFile;
{ Opens file for writing }
var
  Filename: string;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  Filename := ExtractFirstString;

  if not FDisks.OpenFile(Filename, True) then
    SendNak(ERR_FILE_NOT_FOUND)
  else
    SendAck;
end;

procedure TSDShield.DoReadBytes;
{ Read sequential bytes from file }
var
  Count: Byte;
  BytesRead: Integer;
  Buffer: TBytes;
  i: Integer;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  if not FDisks.IsFileOpen then
  begin
    SendNak(ERR_READ_ERROR);
    Exit;
  end;

  Count     := FDataBuffer[1];
  BytesRead := 0;

  if Count > 0 then
  begin
    if not FDisks.ReadBytes(Count, Buffer, BytesRead) then
    begin
      SendNak(ERR_READ_ERROR);
      Exit;
    end;
  end;

  InitResponse;
  FResponseBuffer[0] := RESP_FILE_DATA;
  FResponseBuffer[1] := BytesRead;
  for i := 0 to BytesRead - 1 do
    FResponseBuffer[2 + i] := Buffer[i];
  FResponsePos := BytesRead + 2;
  CommitResponse;
end;

procedure TSDShield.DoWriteBytes;
{ Write sequential bytes to file.
  Invocation 1: FBytesReceived = 1  →  read COUNT, request COUNT more bytes
  Invocation 2: FBytesReceived = 1 + COUNT  →  write FDataBuffer[2..1+COUNT] }
var
  Count: Byte;
  Buffer: TBytes;
  i: Integer;
begin
  if FState = stSending then
  begin
    ClearResponse;
    Exit;
  end;

  Count := FDataBuffer[1];

  { First invocation: only the length byte has arrived }
  if FBytesReceived = FEntry.FixedBytes then
  begin
    if Count = 0 then
      SendAck                     { Zero-length write is valid: nothing more to wait for }
    else
      Inc(FBytesExpected, Count); { Request the payload bytes }
    Exit;
  end;

  { Second invocation: full payload is in FDataBuffer[2..1+Count] }
  if not FDisks.IsFileOpen then
  begin
    SendNak(ERR_WRITE_ERROR);
    Exit;
  end;

  SetLength(Buffer, Count);
  for i := 0 to Count - 1 do
    Buffer[i] := FDataBuffer[2 + i];

  if not FDisks.WriteBytes(Buffer, Count) then
  begin
    SendNak(ERR_WRITE_ERROR);
    Exit;
  end;

  SendAck;
end;

procedure TSDShield.DoDone;
{ Closes any open file. ClearResponse resets FBufferPos to 0 so the next
  command byte lands at FDataBuffer[0] — without it, the byte would be stored
  at offset 1 (left over from ResetForNewCommand) and the command would be
  misread. No response is sent: HandleReceivingParState transitions to stIdle
  when STROBE drops, completing the handshake normally. }
begin
  FDisks.CloseFHandle;
  ClearResponse;
end;

procedure TSDShield.HandleIdleState(NewStrobe: Boolean);
{ Waiting for a new command }
var
  Cmd: Byte;
begin
  if not NewStrobe then
  begin
    { STROBE = 0: no data, or host responding to our ACK }
    FAck := False;
    Exit;
  end;

  { STROBE = 1: host signals data is ready }
  FState        := stReceivingPar;
  Cmd           := FDataBuffer[0];
  FCommandIndex := FindCommand(Cmd);

  if FCommandIndex < 0 then
  begin
    SendNak(ERR_NOT_IMPLEMENTED);
    FState := stSending;
    Exit;
  end;

  FAck := True;
  ResetForNewCommand;

  if (FBytesExpected = 0) and (FStringsExpected = 0) then
    FEntry.CommandHandler;
end;

procedure TSDShield.HandleReceivingParState(NewStrobe: Boolean);
{ Receiving command parameters from host }
begin
  if NewStrobe then
  begin
    FAck := True;
    GetParameter;
  end
  else
  begin
    FAck := False;
    { If the command handler ran and left no response pending, return to idle. }
    if not FResponsePending
       and (FBytesReceived >= FBytesExpected)
       and (FStringsReceived >= FStringsExpected) then
      FState := stIdle;
  end;
end;

procedure TSDShield.HandleDirIn(Data: Byte);
{ DIR = 1: host wants to send }
var
  NewStrobe: Boolean;
begin
  NewStrobe := (Data and CTRL_STROBE_MASK) <> 0;

  case FState of
    stIdle:         HandleIdleState(NewStrobe);
    stReceivingPar: HandleReceivingParState(NewStrobe);
  end;
end;

procedure TSDShield.HandleDirOut(Data: Byte);
{ DIR = 0: free to send to the host }
var
  NewStrobe: Boolean;
begin
  NewStrobe := (Data and CTRL_STROBE_MASK) <> 0;

  if not FResponsePending then
  begin
    FState := stIdle;
    FAck   := False;
    Exit;
  end;

  FState := stSending;

  if NewStrobe then
  begin
    { STROBE = 1: host acknowledged last byte sent }
    AdvanceResponse;
    FAck := False;
  end
  else
    { STROBE = 0: tell host new data is ready }
    FAck := True;
end;

function TSDShield.ReadControl(Data: Byte): Byte;
begin
  FPORTB := Data;
  Result := Data;

  if not FEnabled then
    Exit;

  if (Data and CTRL_DIR_MASK) = 0 then
    HandleDirOut(Data)
  else
    HandleDirIn(Data);
end;

function TSDShield.SendControl: Byte;
begin
  Result := FPORTB;

  if FEnabled then
    if FAck then
      Result := Result or CTRL_ACK_MASK
    else
      Result := Result and not CTRL_ACK_MASK;
end;

function TSDShield.ReceiveData(Data: Byte): Byte;
begin
  Result := Data;

  if not FEnabled then
    Exit;

  if FState = stSending then
    Exit;

  FDataBuffer[FBufferPos] := Data;
  Inc(FBufferPos);
end;

function TSDShield.SendData: Byte;
begin
  if not FEnabled then
  begin
    Result := $FF;
    Exit;
  end;

  if (FState = stSending) and FResponsePending then
    Result := FResponseBuffer[FResponseIndex]
  else
    Result := 0;
end;

end.
