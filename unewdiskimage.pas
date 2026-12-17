unit uNewDiskImage;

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
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls,
  usdcard;

type

  { TfNewDiskImage }

  TfNewDiskImage = class(TForm)
    edtFilename: TEdit;
    edtTracks: TEdit;
    edtSectors: TEdit;
    edtFillPattern: TEdit;
    lblFilename: TLabel;
    lblTracks: TLabel;
    lblSectors: TLabel;
    lblFillPattern: TLabel;
    btnCreate: TButton;
    btnCancel: TButton;
    procedure btnCreateClick(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
    procedure edtFilenameChange(Sender: TObject);
  private
    FDiskImagesDir: string;
    function TryParseNumericValue(const S: string; out Value: Integer): Boolean;
    function GetFilename: string;
    function GetTracks: Integer;
    function GetSectors: Integer;
    function GetFillPattern: Byte;
    function ValidateInputs: Boolean;
    function CheckFileExists: Boolean;
  public
    function Execute(DiskImagesDir: string): Boolean;
  end;

var
  fNewDiskImage: TfNewDiskImage;

implementation

{$R *.lfm}

function TfNewDiskImage.Execute(DiskImagesDir: string): Boolean;
begin
  FDiskImagesDir := DiskImagesDir;

  edtFilename.Text    := 'newimage.dsk';
  edtTracks.Text      := '77';
  edtSectors.Text     := '26';
  edtFillPattern.Text := '$E5';

  btnCreate.Enabled := True;
  Result := ShowModal = mrOk;
end;

function TfNewDiskImage.TryParseNumericValue(const S: string; out Value: Integer): Boolean;
{ Accepts decimal (0-255) or hexadecimal with '$' or '0x'/'0X' prefix ($00-$FF). }
var
  TempStr, HexStr: string;
  Code: Integer;
begin
  Result  := False;
  Value   := 0;
  TempStr := Trim(S);

  if TempStr = '' then
    Exit;

  if TempStr[1] = '$' then
  begin
    { '$' prefix: must be '$' followed by 1 or 2 hex digits }
    if (Length(TempStr) < 2) or (Length(TempStr) > 3) then
      Exit;
    HexStr := TempStr;
  end
  else if (Length(TempStr) >= 2) and (TempStr[1] = '0') and (UpCase(TempStr[2]) = 'X') then
  begin
    { '0x'/'0X' prefix: must be followed by 1 or 2 hex digits }
    HexStr := Copy(TempStr, 3, MaxInt);
    if (HexStr = '') or (Length(HexStr) > 2) then
      Exit;
    HexStr := '$' + HexStr;
  end
  else
  begin
    { Decimal }
    Val(TempStr, Value, Code);
    Result := (Code = 0) and (Value >= 0) and (Value <= 255);
    Exit;
  end;

  Val(HexStr, Value, Code);
  Result := (Code = 0) and (Value >= 0) and (Value <= 255);
end;

function TfNewDiskImage.GetFilename: string;
begin
  Result := Trim(edtFilename.Text);
  if Result = '' then
    Exit;

  if ExtractFileExt(Result) = '' then
    Result := Result + '.dsk';
end;

function TfNewDiskImage.GetTracks: Integer;
begin
  Result := 0;
  TryParseNumericValue(edtTracks.Text, Result);
end;

function TfNewDiskImage.GetSectors: Integer;
begin
  Result := 0;
  TryParseNumericValue(edtSectors.Text, Result);
end;

function TfNewDiskImage.GetFillPattern: Byte;
var
  Value: Integer;
begin
  Result := 0;
  if TryParseNumericValue(edtFillPattern.Text, Value) then
    Result := Byte(Value);
end;

function TfNewDiskImage.ValidateInputs: Boolean;
var
  TracksVal, SectorsVal, FillPatternVal: Integer;
begin
  Result := False;

  if GetFilename = '' then
  begin
    MessageDlg('Error', 'Please enter a filename.', mtError, [mbOK], 0);
    edtFilename.SetFocus;
    Exit;
  end;

  if not TryParseNumericValue(edtTracks.Text, TracksVal) then
  begin
    MessageDlg('Error',
      'Invalid tracks value. Use decimal (1-255) or hexadecimal ($01-$FF or 0x01-0xFF).',
      mtError, [mbOK], 0);
    edtTracks.SetFocus;
    Exit;
  end;

  if (TracksVal < 1) or (TracksVal > 255) then
  begin
    MessageDlg('Error', 'Tracks must be between 1 and 255.', mtError, [mbOK], 0);
    edtTracks.SetFocus;
    Exit;
  end;

  if not TryParseNumericValue(edtSectors.Text, SectorsVal) then
  begin
    MessageDlg('Error',
      'Invalid sectors value. Use decimal (1-255) or hexadecimal ($01-$FF or 0x01-0xFF).',
      mtError, [mbOK], 0);
    edtSectors.SetFocus;
    Exit;
  end;

  if (SectorsVal < 1) or (SectorsVal > 255) then
  begin
    MessageDlg('Error', 'Sectors must be between 1 and 255.', mtError, [mbOK], 0);
    edtSectors.SetFocus;
    Exit;
  end;

  if not TryParseNumericValue(edtFillPattern.Text, FillPatternVal) then
  begin
    MessageDlg('Error',
      'Invalid fill pattern value. Use decimal (0-255) or hexadecimal ($00-$FF or 0x00-0xFF).',
      mtError, [mbOK], 0);
    edtFillPattern.SetFocus;
    Exit;
  end;

  Result := True;
end;

function TfNewDiskImage.CheckFileExists: Boolean;
var
  FullPath: string;
begin
  FullPath := FDiskImagesDir + DirectorySeparator + GetFilename;
  Result   := FileExists(FullPath);

  if Result then
  begin
    MessageDlg('Error', 'A file with that name already exists.', mtError, [mbOK], 0);
    edtFilename.SetFocus;
  end;
end;

procedure TfNewDiskImage.btnCreateClick(Sender: TObject);
var
  Disks: TDisks;
begin
  if not ValidateInputs then
    Exit;

  if CheckFileExists then
    Exit;

  Disks := TDisks.Create;
  try
    Disks.SetDiskImagesDir(FDiskImagesDir);
    if Disks.Format(GetFilename, GetTracks, GetSectors, GetFillPattern) then
      ModalResult := mrOk
    else
    begin
      MessageDlg('Error',
        'Failed to create disk image: ' + GetErrorDescription(Disks.GetErrorCode),
        mtError, [mbOK], 0);
      edtFilename.SetFocus;
      edtFilename.SelectAll;
    end;
  finally
    Disks.Free;
  end;
end;

procedure TfNewDiskImage.btnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TfNewDiskImage.edtFilenameChange(Sender: TObject);
begin
end;

end.
