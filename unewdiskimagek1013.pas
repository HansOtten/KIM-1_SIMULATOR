unit unewdiskimagek1013;

{
  MIT License

  KIM-1 Simulator Copyright (c) 2019, 2026 Hans Otten
  This file Copyright (c) 2026 Eduardo Casino

  New disk image dialog for K-1013 (IMD images only)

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
  uimd;

type
  TfNewDiskImageK1013 = class(TForm)
    cbCompressed: TCheckBox;
    edtFilename: TEdit;
    edtTracks: TEdit;
    edtSectors: TEdit;
    edtFillPattern: TEdit;
    edtSides: TEdit;
    lblFilename: TLabel;
    lblTracks: TLabel;
    lblSectors: TLabel;
    lblFillPattern: TLabel;
    lblBPS: TLabel;
    cbBPS: TComboBox;
    btnCreate: TButton;
    btnCancel: TButton;
    lblSides: TLabel;
    procedure btnCreateClick(Sender: TObject);
    procedure btnCancelClick(Sender: TObject);
  private
    FDiskImagesDir: string;
    function TryParseNumericValue(const S: string; out Value: Integer): Boolean;
    function GetFilename: string;
    function GetSides: Integer;
    function GetTracks: Integer;
    function GetSectors: Integer;
    function GetFillPattern: Byte;
    function ValidateInputs: Boolean;
    function CheckFileExists: Boolean;
  public
    function Execute(DiskImagesDir: string): Boolean;
  end;

implementation

{$R *.lfm}

function TfNewDiskImageK1013.Execute(DiskImagesDir: string): Boolean;
begin
  FDiskImagesDir := DiskImagesDir;

  edtFilename.Text    := 'newimage.imd';
  edtSides.Text       := '1';
  edtTracks.Text      := '77';
  edtSectors.Text     := '26';
  edtFillPattern.Text := '$E5';
  cbCompressed.Checked := False;

  Result := ShowModal = mrOk;
end;

{ Parses a decimal or hexadecimal byte value ($XX or 0xXX notation).
  Returns False if the string is empty, malformed, or outside [0..255]. }
function TfNewDiskImageK1013.TryParseNumericValue(const S: string; out Value: Integer): Boolean;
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
    if (Length(TempStr) < 2) or (Length(TempStr) > 3) then
      Exit;
    HexStr := TempStr;
  end
  else if (Length(TempStr) >= 2) and (TempStr[1] = '0') and (UpCase(TempStr[2]) = 'X') then
  begin
    HexStr := Copy(TempStr, 3, MaxInt);
    if (HexStr = '') or (Length(HexStr) > 2) then
      Exit;
    HexStr := '$' + HexStr;
  end
  else
  begin
    Val(TempStr, Value, Code);
    Result := (Code = 0) and (Value >= 0) and (Value <= 255);
    Exit;
  end;

  Val(HexStr, Value, Code);
  Result := (Code = 0) and (Value >= 0) and (Value <= 255);
end;

function TfNewDiskImageK1013.GetFilename: string;
begin
  Result := Trim(edtFilename.Text);
  if (Result <> '') and (ExtractFileExt(Result) = '') then
    Result := Result + '.imd';
end;

function TfNewDiskImageK1013.GetSides: Integer;
begin
  Result := 0;
  TryParseNumericValue(edtSides.Text, Result);
end;

function TfNewDiskImageK1013.GetTracks: Integer;
begin
  Result := 0;
  TryParseNumericValue(edtTracks.Text, Result);
end;

function TfNewDiskImageK1013.GetSectors: Integer;
begin
  Result := 0;
  TryParseNumericValue(edtSectors.Text, Result);
end;

function TfNewDiskImageK1013.GetFillPattern: Byte;
var
  Value: Integer;
begin
  Result := 0;
  if TryParseNumericValue(edtFillPattern.Text, Value) then
    Result := Byte(Value);
end;

function TfNewDiskImageK1013.ValidateInputs: Boolean;
var
  SidesVal, TracksVal, SectorsVal, FillPatternVal: Integer;
begin
  Result := False;

  if GetFilename = '' then
  begin
    MessageDlg('Error', 'Please enter a filename.', mtError, [mbOK], 0);
    edtFilename.SetFocus;
    Exit;
  end;

  if not TryParseNumericValue(edtSides.Text, SidesVal) then
  begin
    MessageDlg('Error',
      'Invalid sides value. Use decimal (1-255) or hexadecimal ($01-$FF or 0x01-0xFF).',
      mtError, [mbOK], 0);
    edtSides.SetFocus;
    Exit;
  end;

  if (SidesVal < 1) or (SidesVal > MAX_HEADS) then
  begin
    MessageDlg('Error', Format('Sides must be between 1 and %d.', [MAX_HEADS]), mtError, [mbOK], 0);
    edtSides.SetFocus;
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

  if (TracksVal < 1) or (TracksVal > MAX_CYLINDERS) then
  begin
    MessageDlg('Error', Format('Tracks must be between 1 and %d.', [MAX_CYLINDERS]), mtError, [mbOK], 0);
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

  if (SectorsVal < 1) or (SectorsVal > MAX_SECTORS_PER_TRACK) then
  begin
    MessageDlg('Error', Format('Sectors must be between 1 and %d.', [MAX_SECTORS_PER_TRACK]), mtError, [mbOK], 0);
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

function TfNewDiskImageK1013.CheckFileExists: Boolean;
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

procedure TfNewDiskImageK1013.btnCreateClick(Sender: TObject);
var
  Controller: TImdController;
  Status: array of Byte;
begin
  Status := nil;
  if not ValidateInputs then
    Exit;

  if CheckFileExists then
    Exit;

  Controller := TImdController.Create;
  try
    Controller.SetDiskImagesDir(FDiskImagesDir);
    if Controller.NewImage(GetFilename, GetSides, GetTracks, GetSectors, cbBPS.ItemIndex,
                           GetFillPattern, cbCompressed.Checked, Status) then
      ModalResult := mrOk
    else
    begin
      MessageDlg('Error',
        'Failed to create disk image: ' + Controller.GetErrorDescription,
        mtError, [mbOK], 0);
      edtFilename.SetFocus;
      edtFilename.SelectAll;
    end;
  finally
    Controller.Free;
  end;
end;

procedure TfNewDiskImageK1013.btnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

end.
